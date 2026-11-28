// Ejecutar en mongosh autenticado. Consultas no destructivas.
for (const nombre of ['cafeterias_uaa_prueba_dat23','cafeterias_uaa_recovery_dat23']) {
 const d = db.getSiblingDB(nombre);
 printjson({base:nombre,colecciones:d.getCollectionNames(),documentos:d.eventos.countDocuments({}),indices:d.eventos.getIndexes(),huella:d.runCommand({dbHash:1}).collections.eventos});
 printjson(d.eventos.aggregate([{$group:{_id:'$id_campus',eventos:{$sum:1},total:{$sum:'$monto'}}},{$sort:{_id:1}}]).toArray());
}
// Comparación lógica independiente del orden físico de almacenamiento.
const a = db.getSiblingDB('cafeterias_uaa_prueba_dat23').eventos.find().sort({_id:1}).toArray();
const b = db.getSiblingDB('cafeterias_uaa_recovery_dat23').eventos.find().sort({_id:1}).toArray();
printjson({contenido_identico:EJSON.stringify(a)===EJSON.stringify(b),documentos_origen:a.length,documentos_destino:b.length});
