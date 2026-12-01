(() => {
  const lab = db.getSiblingDB('cafeterias_dat28_lab');
  const tipos = ['consulta_menu','consulta_producto','consulta_disponibilidad'];
  const entero = {bsonType:['int','long'], minimum:1};
  const uuid = {bsonType:'string', pattern:'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$'};
  const comunes = {fecha_hora_utc:{bsonType:'date'}, id_campus:entero, tipo_evento:{enum:tipos}, duracion_ms:{bsonType:['int','long'],minimum:0}, resultado:{enum:['ok','error']}};
  const consulta = {_id:{bsonType:'objectId'}, ...comunes, id_evento:entero,id_establecimiento:entero,id_producto:entero};
  const interaccion = {_id:{bsonType:'objectId'}, ...comunes, id_campus:{bsonType:'int',enum:[1,2,3]}, id_evento:{bsonType:'string',pattern:'^DAT28-[0-9]+$'},id_cafeteria:uuid,id_establecimiento:uuid,id_producto:uuid,sintetico:{enum:[true]},contexto:{bsonType:'object',additionalProperties:false,required:['plataforma'],properties:{plataforma:{enum:['movil','web','escritorio']},filtros:{bsonType:'object',additionalProperties:false,properties:{disponible:{bsonType:'bool'},precio_maximo:{bsonType:['int','long','double','decimal'],minimum:0}}}}}};
  function crear(nombre, propiedades, opcionales) {
    const validator = {$jsonSchema:{bsonType:'object',additionalProperties:false,required:Object.keys(propiedades).filter(k=>k!=='_id'&&!opcionales.includes(k)),properties:propiedades}};
    if (!lab.getCollectionNames().includes(nombre)) {
      const r = lab.createCollection(nombre,{validator,validationLevel:'strict',validationAction:'error'});
      if (r.ok !== 1) throw new Error('No se pudo crear '+nombre+': '+EJSON.stringify(r));
    } else {
      const info=lab.getCollectionInfos({name:nombre})[0];
      const canon = v => Array.isArray(v) ? v.map(canon) : v !== null && typeof v === 'object' ? Object.fromEntries(Object.keys(v).sort().map(k=>[k,canon(v[k])])) : v;
      if (JSON.stringify(canon(EJSON.parse(EJSON.stringify(info.options.validator)))) !== JSON.stringify(canon(EJSON.parse(EJSON.stringify(validator))))) throw new Error('Validador existente distinto: no se modifica');
      if ((info.options.validationLevel ?? 'strict') !== 'strict' || (info.options.validationAction ?? 'error') !== 'error') throw new Error('Configuracion existente distinta: no se modifica');
    }
    const c=lab.getCollection(nombre);
    c.createIndex({id_evento:1},{unique:true,name:'id_evento_unico'});
    c.createIndex({id_campus:1,tipo_evento:1},{name:'campus_tipo_evento'});
    if(nombre==='eventos_interaccion') c.createIndex({id_cafeteria:1,id_establecimiento:1,id_producto:1},{name:'cafeteria_establecimiento_producto'});
    print(nombre); printjson(lab.getCollectionInfos({name:nombre})[0].options); printjson(c.getIndexes());
  }
  crear('eventos_consulta',consulta,[]);
  crear('eventos_interaccion',interaccion,['id_producto','contexto']);
  print('P03: colecciones e indices preparados');
})();
