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
  function agrupar(c,campo){print('Agrupacion por '+campo);printjson(c.aggregate([{$group:{_id:'$'+campo,total:{$sum:1},exitos:{$sum:{$cond:[{$eq:['$resultado','ok']},1,0]}},promedio_ms:{$avg:'$duracion_ms'}}},{$sort:{_id:1}}]).toArray());}
  for(const nombre of ['eventos_consulta','eventos_interaccion']){
    verificar(lab.getCollectionNames().includes(nombre));const c=lab.getCollection(nombre);
    print(nombre+' total: '+c.countDocuments({}));
    for(const campo of ['id_campus','id_establecimiento','id_producto','tipo_evento']) agrupar(c,campo);
    if(nombre==='eventos_interaccion') agrupar(c,'id_cafeteria');
    print('Tipos BSON observados');printjson(c.aggregate([{$project:{_id:0,id_evento:{$type:'$id_evento'},fecha:{$type:'$fecha_hora_utc'},campus:{$type:'$id_campus'},producto:{$type:'$id_producto'},contexto:{$type:'$contexto'},duracion:{$type:'$duracion_ms'}}},{$group:{_id:'$$ROOT',total:{$sum:1}}}]).toArray());
  }
  print('P06: consultas completadas; producto null significa ausencia de referencia');
})();
