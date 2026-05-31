/* 
campanna de marketing para fidelizar
realizar proceso que masivamente recorra toda la base de clientes para mailing y categorizacion de los clientes mediantes el calculo de puntajes
procesar todos los clientes
si la renta informada >800k y no vive en:
    la reina >> 85
    las condes >> 80
    vitacura>> 84
        puntaje = renta * 0.03
else if 30 por cada anno que tenga el cliente siempre que
    cliente internacional >> D
    vip >> B
then if puntaje = 0
desde tramo edad el porcentaje del cliente segun la edad y el anno de ejecucion del proceso y aplicarlo a la renta del cliente

simular correo del cliente
    apellido paterno en minus
    edad
    *
    primera letra del nombre
    dia que nacio (2 digitos)
    mes del proceso (usar variable global) << ?por que? 
    agregar el dominio de la empresa "LogiCarg.cl"
    
toda info debe quedar en detalle de clientes

validar proceso, si realmente recorrio todos los clientes de la tabla
if not rollback else commit
se propone una salida >> no se va a hacer
se propone una salida para errores >> no se va a hacer

proceso anonimo
variable global para periodo del proceso formato MMYYYY << fecha de ejecucion
truncar tabla DETALLE_DE_CLIENTES
variable global para 
    periodo de proceso
    mes del proceso
    usar %type << ?para que?
calcular solo en plsql
redondear a valores enteros
*/


TRUNCATE TABLE detalle_de_clientes;

var fecha_ejecucion varchar2(200);
exec :fecha_ejecucion := to_char(sysdate, 'MMYYYY')
var mes_proceso varchar2(200);
exec :mes_proceso := to_char(extract(month from sysdate), 'fm00');

DECLARE
    periodo_proceso      DATE;
    dominio              VARCHAR2(20000) := 'LogiCarg.cl';
    c_start              cliente.id_cli%TYPE;
    c_stop               cliente.id_cli%TYPE;
    c_qt                 NUMBER;
    c_counter            NUMBER := 0;
    ix_c_renta           cliente.renta%TYPE;
    ix_c_comuna          cliente.id_comuna%TYPE;
    ix_c_edad            NUMBER;
    ix_c_dia_cumpleannos VARCHAR2(20000);
    ix_c_tipo            cliente.id_tipo_cli%TYPE;
    ix_c_inicial         VARCHAR2(2000);
    ix_c_apellido1       VARCHAR2(2000);
    ix_c_nombre_completo VARCHAR2(2000);
    ix_c_correo          VARCHAR2(2000);
    ix_c_puntaje         NUMBER;
    ix_c_numrun          cliente.numrun_cli%TYPE;
    -- esto no lo considero correcto, existe alguna mejor manera?
    ix_t_tramo           tramo_edad.porcentaje%TYPE;
BEGIN
    periodo_proceso := TO_DATE ( :fecha_ejecucion, 'MMYYYY' );
    SELECT
        MIN(id_cli),
        MAX(id_cli),
        COUNT(*)
    INTO
        c_start,
        c_stop,
        c_qt
    FROM
        cliente;

    FOR i IN c_start..c_stop LOOP
        ix_c_puntaje := 0;
        IF MOD(i, 5) = 0 THEN
            SELECT
                numrun_cli,
                renta,
                id_comuna,
                round(months_between(sysdate, fecha_nac_cli) / 12,
                      0),
                EXTRACT(DAY FROM fecha_nac_cli),
                id_tipo_cli,
                substr(pnombre_cli, 1, 1),
                lower(appaterno_cli),
                initcap(appaterno_cli
                        || ' '
                        || apmaterno_cli
                        || ' '
                        || pnombre_cli)
            INTO
                ix_c_numrun,
                ix_c_renta,
                ix_c_comuna,
                ix_c_edad,
                ix_c_dia_cumpleannos,
                ix_c_tipo,
                ix_c_inicial,
                ix_c_apellido1,
                ix_c_nombre_completo
            FROM
                cliente
            WHERE
                id_cli = i;

            IF
                ix_c_renta > 800000
                AND ix_c_comuna not IN ( 80, 84, 85 )
            THEN
                ix_c_puntaje := ix_c_renta * 0.03;
            ELSIF ix_c_tipo IN ( 'B', 'D' ) THEN
                ix_c_puntaje := ix_c_edad * 30;
            END IF;
            IF ix_c_puntaje = 0 THEN
            
            /*
                tramo 1 >> 1-9 >> 5% 
                tramo 2 >> 10-15 >> 7%
                tramo 3 >> 16-25 >> 8%
                tramo 4 >> 26-10000 >> 11%
            */

                SELECT
                    porcentaje
                INTO ix_t_tramo
                FROM
                    tramo_edad
                WHERE
                        anno_vig = EXTRACT(YEAR FROM sysdate)
                    AND ix_c_edad BETWEEN tramo_inf AND tramo_sup;

                ix_c_puntaje := ix_c_renta * (ix_t_tramo/100);
            END IF;

            ix_c_correo := ix_c_apellido1
                           || to_char(ix_c_edad)
                           || '*'
                           || ix_c_inicial
                           || to_char(ix_c_dia_cumpleannos)
                           || :mes_proceso
                           || '@'
                           || dominio;

            c_counter := c_counter + 1;
            INSERT INTO detalle_de_clientes VALUES ( i,
                                                     ix_c_numrun,
                                                     ix_c_nombre_completo,
                                                     ix_c_edad,
                                                     ix_c_puntaje,
                                                     ix_c_correo,
                                                     to_char(periodo_proceso, 'MM/YYYY') );

        END IF;
    END LOOP;

    IF c_counter = c_qt THEN
        COMMIT;
    ELSE
        ROLLBACK;
    END IF;
END;
/