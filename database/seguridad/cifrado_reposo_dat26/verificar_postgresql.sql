SELECT * FROM prueba_cifrado_dat26 ORDER BY id;
SELECT COUNT(*) AS registros, encode(sha256(convert_to(string_agg(id::text || ':' || descripcion, '|' ORDER BY id),'UTF8')), 'hex') AS sha256 FROM prueba_cifrado_dat26;
