(() => {
  function verificar(condicion, mensaje = 'Comprobacion fallida') {
    if (!condicion) throw new Error(mensaje);
  }
  function igual(actual, esperado, mensaje = 'Valores distintos') {
    if (EJSON.stringify(actual) !== EJSON.stringify(esperado)) {
      throw new Error(mensaje + ': actual=' + EJSON.stringify(actual) + ', esperado=' + EJSON.stringify(esperado));
    }
  }
  const lab=db.getSiblingDB('cafeterias_dat28_lab');
  let ok=0;let fail=0;
  function prueba(nombre,fn){try{fn();ok++;print('[OK] '+nombre);}catch(e){fail++;print('[FAIL] '+nombre+': '+e.message);}}
  function rechazo(c,d,codigo){let error;try{c.insertOne(d);}catch(e){error=e;}if(!error){c.deleteOne({_id:d._id});throw Error('Insercion invalida aceptada; documento de prueba retirado');}igual(error.code,codigo);}
  for(const nombre of ['eventos_consulta','eventos_interaccion']){
    const c=lab.getCollection(nombre);const esConsulta=nombre==='eventos_consulta';
    const antes=EJSON.stringify(c.find().sort({id_evento:1}).toArray());
    prueba(nombre+' seis ejemplos',()=>igual(c.countDocuments({}),6));
    prueba(nombre+' integridad interna',()=>{const r=lab.runCommand({validate:nombre,full:true});if(r.ok!==1) throw new Error("validate fallo: "+EJSON.stringify(r));igual(r.valid,true);igual(Number(r.nInvalidDocuments),0);});
    const base=c.findOne();verificar(base,'Ejecutar 02 primero');delete base._id;
    function nuevo(){return {...base,_id:new ObjectId(),id_evento:esConsulta?NumberInt(999999):'DAT28-999999'};}
    prueba(nombre+' campo obligatorio ausente',()=>{const d=nuevo();delete d.fecha_hora_utc;rechazo(c,d,121);});
    prueba(nombre+' tipo BSON incorrecto',()=>rechazo(c,{...nuevo(),duracion_ms:'100'},121));
    prueba(nombre+' tipo evento no permitido',()=>rechazo(c,{...nuevo(),tipo_evento:'invalido'},121));
    prueba(nombre+' campo adicional no permitido',()=>rechazo(c,{...nuevo(),campo_no_autorizado:true},121));
    prueba(nombre+' identificador duplicado',()=>rechazo(c,{...base,_id:new ObjectId()},11000));
    if(!esConsulta){
      prueba('UUID invalido rechazado',()=>rechazo(c,{...nuevo(),id_cafeteria:'incorrecto'},121));
      prueba('campos opcionales ausentes y presentes',()=>{verificar(c.countDocuments({contexto:{$exists:false}})>0);verificar(c.countDocuments({contexto:{$exists:true}})>0);verificar(c.countDocuments({id_producto:{$exists:false}})>0);});
      prueba('tres campus sinteticos',()=>igual(c.distinct('id_campus').map(Number).sort(),[1,2,3]));
    }
    prueba(nombre+' documentos completos conservados',()=>igual(EJSON.stringify(c.find().sort({id_evento:1}).toArray()),antes));
  }
  prueba('DAT-30 conserva conteo',()=>igual(db.getSiblingDB('cafeterias_dat30_lab').eventos_sinteticos.countDocuments({}),100000));
  print('===== RESULTADO DAT-28 =====');print('Aprobadas: '+ok);print('Fallidas: '+fail);quit(fail?1:0);
})();
