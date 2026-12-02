
-- CONSULTAS
/* 1. Obtén nombre y apellidos del usuario (Gestor) y el nombre 
de la sucursal que administra, correspondientes a la sucursal que 
acumula el mayor número histórico de retrasos en las devoluciones. 
Se considera un retraso cuando la 'fechaDevolucionEfectiva' es mayor 
a la 'fechaLimiteDevolucion', o bien cuando aún no se ha devuelto y la fecha actual 
ya ha superado el límite de devolución. Muestra solo al gestor con más incidencias.*/

SELECT u.nombre, u.apellido, s.nombreSucursal, COUNT(a.id) AS total_retrasos
FROM Usuarios u
JOIN Gestores g ON u.id = g.usuarioId
JOIN Sucursales s ON g.id = s.gestorId
JOIN CopiasFisicas cf ON s.id = cf.sucursalId
JOIN Alquileres a ON cf.codigoBarras = a.copiaFisicaCodigoBarras
WHERE a.fechaDevolucionEfectiva > a.fechaLimiteDevolucion 
   OR (a.fechaDevolucionEfectiva IS NULL AND CURDATE() > a.fechaLimiteDevolucion)
GROUP BY s.id, u.nombre, u.apellido, s.nombreSucursal
ORDER BY total_retrasos DESC
LIMIT 1;


/* 2. Encuentra el nombre, apellidos y teléfono 
de los clientes que han alquilado libros del género 'Ciencia Ficción' 
en más de 3 ocasiones durante el año actual. */

SELECT u.nombre, u.apellido, u.telefono 
FROM usuarios u
JOIN clientes c ON u.id = c.usuarioId
JOIN alquileres a ON c.id = a.clienteId
JOIN copiasfisicas cf ON a.copiaFisicaCodigoBarras = cf.codigoBarras
JOIN libros l ON cf.libroIsbn = l.isbn
JOIN librosgeneros lg ON l.isbn = lg.libroIsbn
JOIN generos g ON lg.generoId = g.id
WHERE g.nombre = 'Ciencia Ficción'
  AND YEAR(a.fechaAlquiler) = YEAR(CURDATE())
GROUP BY c.id, u.nombre, u.apellido, u.telefono
HAVING COUNT(DISTINCT a.id) > 3;

/* 3. Muestra el título y el ISBN de todos los libros que nunca han sido 
alquilados por un cliente que se encuentre actualmente sancionado.*/

SELECT l.titulo, l.isbn
FROM Libros l
WHERE l.isbn NOT IN (
    SELECT cf.libroIsbn
    FROM CopiasFisicas cf
    JOIN Alquileres a ON cf.codigoBarras = a.copiaFisicaCodigoBarras
    JOIN Clientes c ON a.clienteId = c.id
    WHERE c.fechaSancion IS NOT NULL
);


/* 4. Obtén el 'numeroSocio', el 'nombre' y los 'apellidos' de aquellos clientes 
que cumplan simultáneamente las siguientes tres condiciones:   
	- Han realizado alquileres en al menos 2 sucursales diferentes durante 
			el último año (los últimos 12 meses desde hoy).   
	- Todos los libros que han alquilado en esos alquileres del último año 
			fueron publicados después del fallecimiento de alguno de sus autores 
			(es decir, el escritor falleció antes de la fecha de publicación del libro).
	- La mayoría de sus alquileres históricos (más del 50% del total de alquileres 
			que ha hecho el cliente en toda su vida) han sido de 
			libros en idioma 'Español'.
*/

SELECT c.numeroSocio, u.nombre, u.apellido
FROM Usuarios u
JOIN Clientes c ON u.id = c.usuarioId
JOIN Alquileres a ON c.id = a.clienteId
JOIN CopiasFisicas cf ON a.copiaFisicaCodigoBarras = cf.codigoBarras
WHERE a.fechaAlquiler >= DATE_SUB(CURDATE(), INTERVAL 1 YEAR)
GROUP BY c.id, c.numeroSocio, u.nombre, u.apellido
HAVING COUNT(DISTINCT cf.sucursalId) >= 2
   -- 2. TODOS los alquileres del último año cumplen la condición:
   -- el total de alquileres del último año es igual a los que tienen autor fallecido antes de publicar
	AND (
       SELECT COUNT(*)
       FROM Alquileres a1
       WHERE a1.clienteId = c.id
         AND a1.fechaAlquiler >= DATE_SUB(CURDATE(), INTERVAL 1 YEAR)
   ) = (
       SELECT COUNT(*)
       FROM Alquileres a2
       JOIN CopiasFisicas cf2 ON a2.copiaFisicaCodigoBarras = cf2.codigoBarras
       JOIN Libros l2 ON cf2.libroIsbn = l2.isbn
       WHERE a2.clienteId = c.id
         AND a2.fechaAlquiler >= DATE_SUB(CURDATE(), INTERVAL 1 YEAR)
         AND l2.isbn IN (
             SELECT le2.libroIsbn
             FROM LibrosEscritores le2
             JOIN Escritores e2 ON le2.escritorId = e2.id
             WHERE e2.fechaMuerte IS NOT NULL
               AND l2.añoPublicacion > e2.fechaMuerte
         )
   )
   -- 3. Más del 50% de sus alquileres históricos en Español
   AND (
       SELECT COUNT(*)
       FROM Alquileres a3
       JOIN CopiasFisicas cf3 ON a3.copiaFisicaCodigoBarras = cf3.codigoBarras
       JOIN Libros l3 ON cf3.libroIsbn = l3.isbn
       WHERE a3.clienteId = c.id
         AND l3.idioma = 'Español'
   ) > (
       SELECT COUNT(*)
       FROM Alquileres a4
       JOIN CopiasFisicas cf4 ON a4.copiaFisicaCodigoBarras = cf4.codigoBarras
       JOIN Libros l4 ON cf4.libroIsbn = l4.isbn
       WHERE a4.clienteId = c.id
         AND l4.idioma != 'Español'
   );

