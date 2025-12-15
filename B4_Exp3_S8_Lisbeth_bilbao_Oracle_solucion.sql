/* =====================================================================
   PRY2205 - Exp3 - Semana 8 (Forma C)
   SCRIPT DE ENTREGA COMPLETO (CASO 1 + CASO 2 + CASO 3 + ÍNDICES)
   - Organizado por usuario, como pide el enunciado.
   - NO usa WITH (ni en CTAS ni en la vista).
   - Se basa en el poblamiento entregado (tablas: LIBRO, EJEMPLAR, PRESTAMO, ALUMNO, CARRERA, REBAJA_MULTA).
   ===================================================================== */

-- =========================================================
-- [0] (SYS o SYSTEM)  CASO 1: ROLES / USUARIOS / PRIVILEGIOS
-- =========================================================
ALTER SESSION SET CONTAINER = XEPDB1;

-- Si estás re-ejecutando (opcional):
-- DROP USER PRY2205_USER2 CASCADE;
-- DROP USER PRY2205_USER1 CASCADE;
-- DROP ROLE PRY2205_ROL_P;
-- DROP ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_P;

-- Privilegios de sistema
GRANT CREATE SESSION TO PRY2205_ROL_D;
GRANT CREATE TABLE   TO PRY2205_ROL_D;
GRANT CREATE VIEW    TO PRY2205_ROL_D;
GRANT CREATE SYNONYM TO PRY2205_ROL_D;
GRANT CREATE TRIGGER TO PRY2205_ROL_D;

GRANT CREATE SESSION  TO PRY2205_ROL_P;
GRANT CREATE TABLE    TO PRY2205_ROL_P;
GRANT CREATE SEQUENCE TO PRY2205_ROL_P;
GRANT CREATE TRIGGER TO PRY2205_ROL_P;

-- Para sinónimos públicos
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;

-- Crear usuarios
CREATE USER PRY2205_USER1
IDENTIFIED BY "Usr1_Duoc_2025*01"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON USERS;
CREATE USER PRY2205_USER2
IDENTIFIED BY "Usr2_Duoc_2025*01"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON USERS;

GRANT PRY2205_ROL_D TO PRY2205_USER1;
GRANT PRY2205_ROL_P TO PRY2205_USER2;

ALTER USER PRY2205_USER1 DEFAULT ROLE PRY2205_ROL_D;
ALTER USER PRY2205_USER2 DEFAULT ROLE PRY2205_ROL_P;

-- =========================================================
-- [1] (Conectar como PRY2205_USER1)  CASO 1: SINÓNIMOS + GRANTS
-- =========================================================
-- IMPORTANTE:
-- Este script ASUME que YA ejecutaste el poblamiento / creación de esquema, 
-- despues de poblar se deben ejecutar las consultas para validar las salidas de los datos. 
-- en el esquema de PRY2205_USER1 (o que las tablas existen en USER1).


/*
IMPORTANTE: DEBEMOS CONECTARNOS CON EL PRIMER USUARIO:
CONNECTARSE CON: PRY2205_USER1/"Usr1_Duoc_2025*01"
*/

-- (Opcional) limpiar sinónimos si re-ejecutas
-- DROP PUBLIC SYNONYM LIBRO;
-- DROP PUBLIC SYNONYM EJEMPLAR;
-- DROP PUBLIC SYNONYM PRESTAMO;
-- DROP PUBLIC SYNONYM ALUMNO;
-- DROP PUBLIC SYNONYM CARRERA;
-- DROP PUBLIC SYNONYM REBAJA_MULTA;

-- Sinónimos PÚBLICOS 
CREATE PUBLIC SYNONYM LIBRO        FOR PRY2205_USER1.LIBRO;
CREATE PUBLIC SYNONYM EJEMPLAR     FOR PRY2205_USER1.EJEMPLAR;
CREATE PUBLIC SYNONYM PRESTAMO     FOR PRY2205_USER1.PRESTAMO;
CREATE PUBLIC SYNONYM ALUMNO       FOR PRY2205_USER1.ALUMNO;
CREATE PUBLIC SYNONYM CARRERA      FOR PRY2205_USER1.CARRERA;
CREATE PUBLIC SYNONYM REBAJA_MULTA FOR PRY2205_USER1.REBAJA_MULTA;

-- Privilegios de OBJETO (mínimos) para que USER2 pueda construir/consultar el informe del Caso 2
    GRANT SELECT ON PRY2205_USER1.LIBRO    TO PRY2205_ROL_P;
    GRANT SELECT ON PRY2205_USER1.EJEMPLAR TO PRY2205_ROL_P;
    GRANT SELECT ON PRY2205_USER1.PRESTAMO TO PRY2205_ROL_P;

-- =========================================================
-- [2] (Conectar como PRY2205_USER2)  CASO 2: CONTROL_STOCK_LIBROS
-- =========================================================

/*
IMPORTANTE: DEBEMOS CONECTARNOS CON EL SEGUNDO USUARIO:
CONNECTARSE CON:    /"Usr2_Duoc_2025*01"
*/

-- Si re-ejecutas (opcional):
-- DROP TABLE CONTROL_STOCK_LIBROS PURGE;
-- DROP SEQUENCE SEQ_CONTROL_STOCK;

-- 1)Secuencia pedida
CREATE SEQUENCE SEQ_CONTROL_STOCK
START WITH 1
INCREMENT BY 1
NOCACHE
NOCYCLE;


-- 2) Generar una consulta con CREATE TABLE AS SELECT e insert a tabla final.
CREATE TABLE CONTROL_STOCK_LIBROS AS
SELECT
  SEQ_CONTROL_STOCK.NEXTVAL AS NRO_CORRELATIVO,
  x.ID_LIBRO,
  x.NOMBRE_LIBRO,
  x.TOTAL_EJEMPLARES,
  x.EJEMPLARES_PRESTAMO,
  x.EJEMPLARES_DISPONIBLES,
  x.PORC_EJEMPLARES_PRESTAMO,
  x.IND_STOCK_CRITICO,
  x.FECHA_PROCESO
FROM (
  SELECT
    l.libroid                                              AS ID_LIBRO,
    l.nombre_libro                                         AS NOMBRE_LIBRO,
    COUNT(e.ejemplarid)                                    AS TOTAL_EJEMPLARES,
    NVL(pr.ejemplares_prestamo, 0)                         AS EJEMPLARES_PRESTAMO,
    (COUNT(e.ejemplarid) - NVL(pr.ejemplares_prestamo, 0)) AS EJEMPLARES_DISPONIBLES,
    ROUND((NVL(pr.ejemplares_prestamo, 0) / NULLIF(COUNT(e.ejemplarid), 0)) * 100)
                                                           AS PORC_EJEMPLARES_PRESTAMO,
    CASE
      WHEN (COUNT(e.ejemplarid) - NVL(pr.ejemplares_prestamo, 0)) > 2 THEN 'S'
      ELSE 'N'
    END                                                    AS IND_STOCK_CRITICO,
    TO_CHAR(TRUNC(ADD_MONTHS(SYSDATE,-24),'MM'), 'MM/YYYY') AS FECHA_PROCESO
  FROM  LIBRO l
  JOIN  EJEMPLAR e
    ON  e.libroid = l.libroid
  LEFT JOIN (
    SELECT
      p.libroid,
      COUNT(DISTINCT p.ejemplarid) AS ejemplares_prestamo
    FROM  PRESTAMO p
    WHERE p.empleadoid IN (190,180,150)
      AND p.fecha_inicio >= TRUNC(ADD_MONTHS(SYSDATE,-24),'MM')
      AND p.fecha_inicio <  ADD_MONTHS(TRUNC(ADD_MONTHS(SYSDATE,-24),'MM'), 1)
    GROUP BY p.libroid
  ) pr
    ON pr.libroid = l.libroid
  GROUP BY
    l.libroid,
    l.nombre_libro,
    pr.ejemplares_prestamo
) x;


-- Mostrar informe ordenado por ID del libro
SELECT *
FROM   CONTROL_STOCK_LIBROS
ORDER BY ID_LIBRO;

-- =========================================================
-- [3] (Conectar como PRY2205_USER1)  CASO 3.1: VW_DETALLE_MULTAS
-- =========================================================

/*
IMPORTANTE: DEBEMOS CONECTARNOS CON EL PRIMER USUARIO:
CONNECTARSE CON: PRY2205_USER1/"Usr1_Duoc_2025*01"
*/

-- Vista (sin WITH) — usando sinónimos públicos del Caso 1
-- Reglas:
-- - Solo préstamos con fecha_termino de hace 2 años (año = año actual - 2)
-- - Solo entregas con atraso (fecha_termino < fecha_entrega)
-- - Multa = 3% del precio del libro por cada día de atraso
-- - Descuento por convenio: se toma de REBAJA_MULTA (porc_rebaja_multa)
-- - Orden por fecha_entrega DESC

CREATE OR REPLACE VIEW VW_DETALLE_MULTAS AS
SELECT
  p.prestamoid                                                      AS ID_PRESTAMO,

  /* nombre completo alumno */
  TRIM(a.nombre || ' ' || a.apaterno || ' ' || a.amaterno)          AS NOMBRE_ALUMNO,

  c.descripcion                                                     AS NOMBRE_CARRERA,

  /* en el modelo no existe "código", usamos ID del libro como código */
  l.libroid                                                         AS COD_LIBRO,

  l.precio                                                          AS PRECIO_LIBRO,

  p.fecha_termino                                                   AS FECHA_TERMINO,
  p.fecha_entrega                                                   AS FECHA_ENTREGA,

  (p.fecha_entrega - p.fecha_termino)                               AS DIAS_ATRASO,

  /* multa base: 3% del precio por cada día de atraso */
  ROUND( (NVL(l.precio,0) * 0.03) * (p.fecha_entrega - p.fecha_termino) ) AS VALOR_MULTA,

  /* % rebaja (solo carreras con convenio existen en REBAJA_MULTA) */
  NVL(rm.porc_rebaja_multa, 0)                                      AS PORC_REBAJA,

  /* multa final con rebaja */
  ROUND(
    ROUND( (NVL(l.precio,0) * 0.03) * (p.fecha_entrega - p.fecha_termino) )
    * (1 - (NVL(rm.porc_rebaja_multa,0) / 100))
  )                                                                 AS MULTA_FINAL
FROM   PRESTAMO p
       JOIN ALUMNO a       ON a.alumnoid  = p.alumnoid
       JOIN CARRERA c      ON c.carreraid = a.carreraid
       JOIN LIBRO l        ON l.libroid   = p.libroid
       LEFT JOIN REBAJA_MULTA rm ON rm.carreraid = c.carreraid
WHERE
       EXTRACT(YEAR FROM p.fecha_termino) = EXTRACT(YEAR FROM SYSDATE) - 2
   AND p.fecha_entrega IS NOT NULL
   AND p.fecha_termino < p.fecha_entrega
ORDER BY
       p.fecha_entrega DESC;

-- Probar vista
SELECT *
FROM   VW_DETALLE_MULTAS;

-- =========================================================
-- [4] (PRY2205_USER1)  CASO 3.2: ÍNDICES (mejora de plan)
-- =========================================================
-- Nota: Esto es lo más lógico para la vista:
-- - filtros por fecha_termino / fecha_entrega
-- - joins por alumnoid, carreraid, libroid

-- Si re-ejecutas (opcional):
-- DROP INDEX IDX_PRESTAMO_FEC_TERMINO;
-- DROP INDEX IDX_PRESTAMO_FEC_ENTREGA;
-- DROP INDEX IDX_PRESTAMO_ALUMNO;
-- DROP INDEX IDX_ALUMNO_CARRERA;

CREATE INDEX IDX_PRESTAMO_FEC_TERMINO ON PRY2205_USER1.PRESTAMO (fecha_termino);
CREATE INDEX IDX_PRESTAMO_FEC_ENTREGA ON PRY2205_USER1.PRESTAMO (fecha_entrega);
CREATE INDEX IDX_PRESTAMO_ALUMNO      ON PRY2205_USER1.PRESTAMO (alumnoid);
CREATE INDEX IDX_ALUMNO_CARRERA       ON PRY2205_USER1.ALUMNO   (carreraid);


--4.1) validacion de indices OK:
SELECT index_name, table_name, status, visibility
FROM   user_indexes
WHERE  index_name IN (
  'IDX_PRESTAMO_FEC_TERMINO',
  'IDX_PRESTAMO_FEC_ENTREGA',
  'IDX_PRESTAMO_ALUMNO',
  'IDX_ALUMNO_CARRERA'
)
ORDER BY index_name;


-- (Opcional) Verificar que la vista sigue funcionando
SELECT COUNT(*) AS TOTAL_FILAS
FROM   VW_DETALLE_MULTAS;
