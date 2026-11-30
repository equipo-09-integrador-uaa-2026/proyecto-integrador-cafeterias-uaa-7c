// Ejecutar bloques por separado en mongosh, no como un único archivo.
// A. Administrador:
printjson(db.getSiblingDB("cafeterias_uaa_analitica").getCollectionNames());
// Seleccionar cafeterias_dat27_lab con use cafeterias_dat27_lab.
printjson(db.usuarios_sinteticos.find().sort({_id:1}).toArray());
printjson(db.usuarios_sinteticos.countDocuments({}));
printjson(db.usuarios_protegidos.find().toArray());
printjson(db.getRole("lector_protegido_dat27",{showPrivileges:true}));
printjson(db.getUser("cafeterias_dat27_lector"));
// B. Nueva sesión autenticada como cafeterias_dat27_lector, authSource cafeterias_dat27_lab.
// Seleccionar cafeterias_dat27_lab. Ejecutar negativas individualmente (Unauthorized).
printjson(db.usuarios_protegidos.find().toArray());
printjson(db.usuarios_sinteticos.find().toArray());
printjson(db.usuarios_sinteticos.updateOne({_id:-999},{$set:{nombre:"Prueba no autorizada"}}));
printjson(db.usuarios_protegidos.aggregate([{$group:{_id:"$campus",total:{$sum:1}}},{$sort:{_id:1}}]).toArray());
// C. Regresar a sesión administrativa; comparar contra hash inicial.
printjson(db.runCommand({dbHash:1,collections:["usuarios_sinteticos"]}));
