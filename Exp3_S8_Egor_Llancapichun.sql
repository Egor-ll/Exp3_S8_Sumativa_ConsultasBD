SHOW USER:
-- **** USUARIO ADMIN ****

--**** CREA USUARIO PRY2205_USER1 ****
CREATE USER PRY2205_USER1
IDENTIFIED BY ActividadSumativaS8
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON DATA;

-- ***CREACION DE ROL ***
CREATE ROLE PRY2205_ROL_D;
-- PERMISOS DEL ROL
GRANT CREATE SESSION TO PRY2205_ROL_D;
--CREACION DE OBJETOS 
GRANT CREATE TABLE TO PRY2205_ROL_D;
GRANT CREATE INDEX TO PRY2205_ROL_D;
GRANT CREATE VIEW TO PRY2205_ROL_D;
-- CREACION DE SINONIMOS
GRANT CREATE SYNONYM TO PRY2205_ROL_D;
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;
-- ASIGNACION DE ROL A USUARIO 
GRANT PRY2205_ROL_D TO PRY2205_USER1;

-- ** CREACION USUARIO PRY2205_USER2 ****
CREATE USER PRY2205_USER2 
IDENTIFIED BY ActividadSumativaS8
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA 50M ON DATA;
-- CREACION DE ROL 
CREATE ROLE PRY2205_ROL_P;
-- PERMISOS DE CONECXION 
GRANT CREATE SESSION TO PRY2205_ROL_P;
--PERMISOS CREACION DE OBJETOS
GRANT CREATE TABLE TO PRY2205_USER2;
GRANT CREATE SEQUENCE TO PRY2205_USER2;
GRANT CREATE TRIGGER TO PRY2205_USER2;
-- ASIGNACION DE ROL 
GRANT PRY2205_ROL_P TO PRY2205_USER2;
-- PERMISOS SOBRE DATOS
GRANT SELECT ON PRY2205_USER1.LIBRO     TO PRY2205_USER2;
GRANT SELECT ON PRY2205_USER1.EJEMPLAR  TO PRY2205_USER2;
GRANT SELECT ON PRY2205_USER1.PRESTAMO  TO PRY2205_USER2;
GRANT SELECT ON PRY2205_USER1.EMPLEADO  TO PRY2205_USER2;

--- **** USUARIO PRY2205_USER1 **** 
-- ****************** ELIMINACI�N DE TABLAS *****************
-- ****************** CREACION DE TABLAS *****************
-- ****************** POBLADO DE TABLAS *****************

-- CASO 3;
-- CREACION DE VISTA 
CREATE OR REPLACE VIEW VW_DETALLE_MULTAS AS
SELECT
    p.prestamoid                                  AS id_prestamo,
    INITCAP(a.nombre || ' ' || a.apaterno)        AS nombre_alumno,
    INITCAP(c.descripcion)                        AS nombre_carrera,
    l.libroid                                     AS id_libro,
    '$' || TO_CHAR(l.precio, 'FM999G999G999')     AS valor_libro,
    p.fecha_termino                               AS fecha_termino,
    p.fecha_entrega                               AS fecha_entrega,
    (p.fecha_entrega - p.fecha_termino)           AS dias_atraso,
    '$' || TO_CHAR(
        (p.fecha_entrega - p.fecha_termino) * (l.precio * 0.03), 'FM999G999G999') AS valor_multa,
    NVL(rm.porc_rebaja_multa, 0) / 100    AS porcentaje_rebaja_milta,
    '$' || TO_CHAR(
        (p.fecha_entrega - p.fecha_termino)
        * (l.precio * 0.03)
        * (1 - NVL(rm.porc_rebaja_multa, 0) / 100), 'FM999G999G999') AS valor_rebajado
FROM prestamo p
JOIN alumno a
    ON p.alumnoid = a.alumnoid
JOIN carrera c
    ON a.carreraid = c.carreraid
JOIN libro l
    ON p.libroid = l.libroid
LEFT JOIN rebaja_multa rm
    ON c.carreraid = rm.carreraid
WHERE
    EXTRACT(YEAR FROM p.fecha_termino) =
        EXTRACT(YEAR FROM SYSDATE) - 2
AND p.fecha_entrega > p.fecha_termino
ORDER BY
    p.fecha_entrega DESC;

-- VALIDACION 
SELECT *
FROM VW_DETALLE_MULTAS;

-- CREACION DE INDICES PARA MEJORAR VISTA
-- Índice para optimizar la búsqueda de préstamos por fecha de término
CREATE INDEX idx_prestamo_fecha_termino ON prestamo (fecha_termino);
-- Índice para optimizar el acceso a los datos de los alumnos por su ID
CREATE INDEX idx_alumno_id ON alumno (alumnoid);
-- Índice para optimizar el acceso a las carreras por carreraid
CREATE INDEX idx_carrera_id ON carrera (carreraid);
-- Índice para optimizar el acceso a los libros por libroid
CREATE INDEX idx_libro_id ON libro (libroid);
-- Índice compuesto para optimizar la búsqueda de préstamos con fecha de término y entrega
CREATE INDEX idx_prestamo_fecha ON prestamo (fecha_termino, fecha_entrega);
-- VERIFICACION DEL PLAN DE EJECUCION 
EXPLAIN PLAN FOR
SELECT * 
FROM VW_DETALLE_MULTAS;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- **** USUARIO PRY2205S8_PRY2205_USER2 ***
-- CREACION DE TABLA 
CREATE TABLE CONTROL_STOCK_LIBROS AS
SELECT
    l.libroid                       AS libro_id,
    INITCAP(l.nombre_libro)         AS nombre_libro,
    COUNT(e.ejemplarid)             AS total_ejemplares,
    COUNT(p.prestamoid)             AS en_prestamos,
    COUNT(e.ejemplarid)
  - COUNT(p.prestamoid)         AS disponibles,
    ROUND( COUNT(p.prestamoid) / NULLIF(COUNT(e.ejemplarid),0) * 100, 2 ) AS porcentaje_prestamo,

    CASE WHEN (COUNT(e.ejemplarid) - COUNT(p.prestamoid)) > 2 THEN 'S' ELSE 'N' END AS stock_critico
FROM libro l
JOIN ejemplar e
    ON l.libroid = e.libroid
LEFT JOIN prestamo p
    ON e.libroid = p.libroid
   AND e.ejemplarid = p.ejemplarid
   AND EXTRACT(YEAR FROM p.fecha_inicio) = EXTRACT(YEAR FROM SYSDATE) - 2
   AND p.empleadoid IN (190,180,150)
GROUP BY
    l.libroid,
    l.nombre_libro
ORDER BY
    l.libroid;
    
-- PK LOGICA 
ALTER TABLE CONTROL_STOCK_LIBROS
ADD id_tmp NUMBER;

UPDATE CONTROL_STOCK_LIBROS
SET id_tmp = ROWNUM;

ALTER TABLE CONTROL_STOCK_LIBROS
DROP COLUMN id_tmp;

-- VERIFICACION 
SELECT correlativo, id_libro, ejemplares_prestamo, porc_ejemplares_prestamo
FROM CONTROL_STOCK_LIBROS
ORDER BY correlativo;




