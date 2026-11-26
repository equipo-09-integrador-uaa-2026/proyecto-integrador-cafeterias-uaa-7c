
const base = db.getSiblingDB("cafeterias_uaa_analitica");

base.createUser({
  user: process.env.MONGO_APP_USER,
  pwd: process.env.MONGO_APP_PASSWORD,
  roles: [
    {
      role: "readWrite",
      db: "cafeterias_uaa_analitica"
    }
  ]
});

print("Usuario de analitica creado en MongoDB");
