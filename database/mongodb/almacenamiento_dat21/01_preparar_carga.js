const lab = db.getSiblingDB("cafeterias_dat21_lab");

if (lab.getCollectionNames().length !== 0) {
    throw Error("La base DAT-21 ya contiene colecciones.");
}

lab.createCollection("eventos_sinteticos");

const c = lab.eventos_sinteticos;

c.createIndex({ id_evento: 1 }, { unique: true });
c.createIndex({ id_campus: 1 });

print("===== PREPARACION MONGODB DAT-21 =====");
print("Base: " + lab.getName());
print("Coleccion: eventos_sinteticos");
print("Documentos: " + c.countDocuments());

printjson(c.getIndexes());

print("RESULTADO: APROBADO");