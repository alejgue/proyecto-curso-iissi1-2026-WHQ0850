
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
en más de 3 ocasiones durante el año actual y ordenalo de mayor a menor. */

SELECT u.nombre, u.apellido, u.telefono, COUNT(DISTINCT a.id) AS veces_alquilado  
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
HAVING veces_alquilado  > 3
ORDER BY veces_alquilado DESC;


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


/* 4. Obtén el título, el ISBN y el número total de copias físicas de cada libro 
en cada sucursal, mostrando todos los libros del catálogo y todas las sucursales 
(aunque una sucursal no tenga copias de un libro o el contador sea 0). */

SELECT s.nombreSucursal, l.titulo, l.isbn, COUNT(cf.codigoBarras) AS total_copias
FROM libros l
JOIN sucursales s
LEFT JOIN copiasfisicas cf ON (l.isbn, s.id) = (cf.libroIsbn, cf.sucursalId)
GROUP BY s.id, s.nombreSucursal, l.isbn, l.titulo;

/* OTRA FORMA
SELECT s.nombreSucursal, l.titulo, l.isbn, COUNT(cf.codigoBarras) AS total_copias
FROM libros l
CROSS JOIN sucursales s
LEFT JOIN copiasfisicas cf
    ON cf.libroIsbn = l.isbn
   AND cf.sucursalId = s.id
GROUP BY s.id, s.nombreSucursal, l.isbn, l.titulo
ORDER BY s.nombreSucursal, l.titulo;
*/


/* 5. Muestra los datos de aquellas sucursales que no registren (tengan) ningún alquiler 
realizado por clientes actualmente sancionados. Resuelve la consulta utilizando 
NOT EXISTS (sin emplear NOT IN). */

SELECT *
FROM sucursales s
WHERE NOT EXISTS ( -- Si la subconsulta no encuentra ninguna fila que cumpla ambas cosas para esa sucursal, la sucursal se incluye en el resultado; si encuentra al menos una, se descarta.
	SELECT cf.sucursalId -- puedes poner 1, ya que no vas a usar ningun dato, solo importa si existe o no coincidencia
	FROM copiasfisicas cf
	JOIN alquileres a ON cf.codigoBarras = a.copiaFisicaCodigoBarras
	JOIN clientes c ON a.clienteId = c.id
	WHERE cf.sucursalId = s.id -- Para que revise esa sucursal concreta s y no todas
		AND c.fechaSancion IS NOT NULL
);
