// Ejecutar en mongosh autenticado. No modifica la base de analítica.
const origen = db.getSiblingDB('cafeterias_uaa_prueba_dat23');
if (origen.getCollectionNames().length !== 0) throw new Error('El origen ya contiene colecciones; no repetir la carga.');
printjson(origen.eventos.insertMany(Array.from({length:100}, (_,i)=>({id_evento:i+1,id_campus:(i%3)+1,tipo_evento:'PEDIDO_SIMULADO',monto:20+(i%10)*5,sintetico:true}))));
print(origen.eventos.createIndex({id_evento:1},{unique:true}));
print(origen.eventos.createIndex({id_campus:1}));
