// DAT-27 / #106. Sesión administrativa mongosh; ejecutar solo en laboratorio nuevo.
const lab = db.getSiblingDB("cafeterias_dat27_lab");
if (lab.getCollectionNames().length || lab.getUser("cafeterias_dat27_lector") || lab.getRole("lector_protegido_dat27")) throw new Error("Laboratorio existente; no repetir");
lab.usuarios_sinteticos.insertMany([
 {_id:1,nombre:"Ana Prueba",correo:"ana.prueba@example.com",campus:"Central"},
 {_id:2,nombre:"Luis Ejemplo",correo:"luis.ejemplo@example.com",campus:"Sur"},
 {_id:3,nombre:"Maria Demo",correo:"maria.demo@example.com",campus:"Posta Zootecnica"}
]);
printjson(lab.runCommand({dbHash:1,collections:["usuarios_sinteticos"]}));
lab.createView("usuarios_protegidos","usuarios_sinteticos",[{$project:{_id:0,nombre_enmascarado:{$concat:[{$substrCP:["$nombre",0,1]},"*****"]},correo_enmascarado:{$concat:[{$substrCP:["$correo",0,1]},"*****@*****"]},campus:1}}]);
lab.createRole({role:"lector_protegido_dat27",privileges:[{resource:{db:"cafeterias_dat27_lab",collection:"usuarios_protegidos"},actions:["find"]}],roles:[]});
lab.createUser({user:"cafeterias_dat27_lector",pwd:passwordPrompt(),roles:[{role:"lector_protegido_dat27",db:"cafeterias_dat27_lab"}]});
