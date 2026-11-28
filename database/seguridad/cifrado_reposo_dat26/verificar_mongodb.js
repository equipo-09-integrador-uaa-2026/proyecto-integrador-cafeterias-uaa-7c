db = db.getSiblingDB("dat26_lab");
printjson(db.prueba_cifrado_dat26.find().sort({_id:1}).toArray());
printjson(db.runCommand({dbHash:1,collections:["prueba_cifrado_dat26"]}));
