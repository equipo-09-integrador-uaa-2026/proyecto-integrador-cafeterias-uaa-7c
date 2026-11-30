const lab = db.getSiblingDB("cafeterias_dat30_lab");
if (lab.getCollectionNames().includes("eventos_sinteticos")) throw Error("Coleccion existente; no repetir preparacion");
lab.createCollection("eventos_sinteticos");
lab.eventos_sinteticos.createIndex({id_evento:1},{unique:true});
lab.eventos_sinteticos.createIndex({id_campus:1});
printjson(lab.eventos_sinteticos.getIndexes());
print(lab.eventos_sinteticos.countDocuments());
