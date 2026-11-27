
// =====================================================
// DAT-20: Consulta de usuarios y conexiones MongoDB
// Ingenieria de Datos I
// Issue #79
// =====================================================

print("=== USUARIO AUTENTICADO ===");

printjson(db.runCommand({ connectionStatus: 1 }));

print("=== USUARIOS DE APLICACION ===");

printjson(
    db.getSiblingDB("cafeterias_uaa_analitica").getUsers()
);

print("=== ESTADO DE CONEXIONES ===");

printjson(db.serverStatus().connections);

print("=== CONEXIONES DEL USUARIO DE APLICACION ===");

printjson(
    db.getSiblingDB("admin").aggregate([
        {
            $currentOp: {
                allUsers: true,
                idleConnections: true
            }
        },
        {
            $match: {
                "effectiveUsers.user": "cafeterias_analitica"
            }
        },
        {
            $project: {
                _id: 0,
                connectionId: 1,
                appName: 1,
                active: 1,
                effectiveUsers: 1
            }
        }
    ]).toArray()
);
