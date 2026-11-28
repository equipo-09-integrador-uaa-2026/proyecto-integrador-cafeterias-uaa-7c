// DAT-24 - Issue #97
// Ejecutar mediante mongosh como administrador.
// No contiene contrasenas.

const analitica = db.getSiblingDB("cafeterias_uaa_analitica");

if (!analitica.getUser("cafeterias_mongo_lector")) {
    analitica.createUser({
        user: "cafeterias_mongo_lector",
        pwd: passwordPrompt(),
        roles: [
            {
                role: "read",
                db: "cafeterias_uaa_analitica"
            }
        ]
    });
}

printjson(
    db.getSiblingDB("admin").runCommand({
        usersInfo: { forAllDBs: true },
        showCredentials: false
    }).users.map(u => ({
        usuario: u.user,
        base: u.db,
        roles: u.roles
    }))
);