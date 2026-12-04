// INT-03 - Issue #204
// Verificacion de infraestructura analitica MongoDB.

const base = db.getSiblingDB("cafeterias_uaa_analitica");

const usuario = process.env.MONGO_APP_USER;
const clave = process.env.MONGO_APP_PASSWORD;

if (!usuario || !clave) {
    throw new Error("Credenciales no disponibles");
}

base.auth(usuario, clave);

print("\n===== CONEXION MONGODB =====");
printjson(base.runCommand({ ping: 1 }));

print("\n===== AUTENTICACION =====");

const estado = base.runCommand({
    connectionStatus: 1
});

printjson(estado.authInfo.authenticatedUserRoles);

print("\n===== COLECCIONES =====");
printjson(base.getCollectionNames());

const eventos = base.getCollection("eventos_consulta");

print("\n===== DOCUMENTOS =====");
printjson({
    total: eventos.countDocuments({})
});

print("\n===== INDICES =====");
printjson(eventos.getIndexes());

print("\n===== EVENTOS POR CAMPUS =====");

printjson(
    eventos.aggregate([
        {
            $group: {
                _id: "$id_campus",
                total: { $sum: 1 }
            }
        },
        { $sort: { _id: 1 } }
    ]).toArray()
);

print("\n===== EVENTOS POR TIPO =====");

printjson(
    eventos.aggregate([
        {
            $group: {
                _id: "$tipo_evento",
                total: { $sum: 1 }
            }
        },
        { $sort: { _id: 1 } }
    ]).toArray()
);

print("\n===== IDENTIFICADORES DUPLICADOS =====");

printjson(
    eventos.aggregate([
        {
            $group: {
                _id: "$id_evento",
                cantidad: { $sum: 1 }
            }
        },
        {
            $match: {
                cantidad: { $gt: 1 }
            }
        },
        { $count: "duplicados" }
    ]).toArray()
);

print("\nVERIFICACION MONGODB COMPLETADA");