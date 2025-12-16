-------------------------- caso 1 ----------------------------------------
-- sys

ALTER SESSION SET "_Oracle_Script"=TRUE;

CREATE USER PRY2205_USER1
IDENTIFIED BY "USER1_PASS" 
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON USERS;

CREATE ROLE PRY2205_ROL_D;

GRANT CREATE SESSION to PRY2205_ROL_D;
GRANT CREATE TABLE to PRY2205_ROL_D;
GRANT CREATE VIEW to PRY2205_ROL_D;
GRANT CREATE SYNONYM to PRY2205_ROL_D;
GRANT CREATE PUBLIC SYNONYM TO PRY2205_ROL_D;

GRANT PRY2205_ROL_D TO PRY2205_USER1;


CREATE USER PRY2205_USER2
IDENTIFIED BY "USER2_PASS" 
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON USERS;

CREATE ROLE PRY2205_ROL_P;

GRANT CREATE SESSION TO PRY2205_ROL_P;
GRANT CREATE TABLE TO PRY2205_ROL_P;
GRANT CREATE SEQUENCE TO PRY2205_ROL_P;
GRANT CREATE TRIGGER TO PRY2205_ROL_P
GRANT;

GRANT SELECT ON PRY2205_USER1.LIBRO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.PRESTAMO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.EJEMPLAR TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.ALUMNO TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.REBAJA_MULTA TO PRY2205_ROL_P;
GRANT SELECT ON PRY2205_USER1.CARRERA TO PRY2205_ROL_P;

GRANT PRY2205_ROL_P TO PRY2205_USER2;

-- PRY2205_USER1

CREATE PUBLIC SYNONYM LIBRO     FOR PRY2205_USER1.LIBRO;
CREATE PUBLIC SYNONYM PRESTAMO  FOR PRY2205_USER1.PRESTAMO;
CREATE PUBLIC SYNONYM ALUMNO    FOR PRY2205_USER1.ALUMNO;
CREATE PUBLIC SYNONYM EJEMPLAR   FOR PRY2205_USER1.EJEMPLAR;
CREATE PUBLIC SYNONYM REBAJA_MULTA   FOR PRY2205_USER1.REBAJA_MULTA;
CREATE PUBLIC SYNONYM CARRERA   FOR PRY2205_USER1.CARRERA;




------------------------------------------- caso 2 ---------------------------------------------
-- PRY2205_USER2 

drop sequence SEQ_CONTROL_STOCK;

CREATE SEQUENCE SEQ_CONTROL_STOCK
  START WITH 1
  INCREMENT BY 1;

drop table CONTROL_STOCK_LIBROS;

create table CONTROL_STOCK_LIBROS AS
select
SEQ_CONTROL_STOCK.NEXTVAL as "ID_CONTROL",
t.* from (
select
e.libroid as "LIBRO_ID", l.nombre_libro, 
count(e.libroid) as "TOTAL_EJEMPLARES",
nvl(p.EN_PRESTAMO, 0) as "EN_PRESTAMO",
count(e.libroid) - nvl(p.EN_PRESTAMO, 0) as "DISPONIBLES",
round(nvl(p.EN_PRESTAMO, 0) / count(e.libroid) * 100 , 2) as "PORCENTAJE_PRESTAMO",
case 
    when count(e.libroid) - p.EN_PRESTAMO > 2 then 'S'
    else 'N'
end as "STOCK_CRITICO"
from ejemplar e
join libro l
on(e.libroid = l.libroid)
join (select libroid, count(libroid) as "EN_PRESTAMO"
from prestamo
where fecha_termino >= add_months(sysdate, -24)
and empleadoid in (190, 180, 150) 
GROUP BY LIBROID) p
on (l.libroid = p.libroid)
group by e.libroid, l.nombre_libro, p.en_prestamo
ORDER BY 1) t;

select * from control_stock_libros;



------------------------------------------- caso 3 ---------------------------------------
-- PRY2205_USER1

create view VW_DETALLE_MULTAS AS
select p.prestamoid,
a.nombre || ' ' || a.apaterno as NOMBRE_ALUMNO, 
c.descripcion as NOMBRE_CARRERA,
p.libroid as ID_LIBRO,
to_char(l.precio, '$999G999') as VALOR_LIBRO,
p.fecha_termino,  p.fecha_entrega,
p.fecha_entrega - p.fecha_termino as DIAS_ATRASO,
to_char(round((p.fecha_entrega - p.fecha_termino) * (l.precio * 0.03)), '$999G999') as valor_multa,
nvl(r.porc_rebaja_multa, 0) / 100 as PORCENTAJE_REBAJA_MULTA,
to_char(round((p.fecha_entrega - p.fecha_termino) * (l.precio * 0.03) * (1-nvl(r.porc_rebaja_multa, 0) / 100)), '$999G999') AS VALOR_REBAJADO
from prestamo p
join alumno a
on (p.alumnoid = a.alumnoid)
join carrera c
on(a.carreraid = c.carreraid)
join libro l
on(p.libroid = l.libroid)
left join rebaja_multa r
on(a.carreraid = r.carreraid)
WHERE extract (year from p.fecha_termino) = extract(year from add_months(sysdate, -24))
and p.fecha_termino < p.fecha_entrega
ORDER BY p.fecha_entrega desc;


CREATE INDEX IDX_PRESTAMO_FECHA_TERMINO
ON PRESTAMO (FECHA_TERMINO);
CREATE INDEX IDX_PRESTAMO_FECHA_ENTREGA
ON PRESTAMO (FECHA_ENTREGA);

select * from VW_DETALLE_MULTAS;







