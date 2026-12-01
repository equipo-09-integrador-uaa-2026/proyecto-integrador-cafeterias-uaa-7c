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
  const tipos=['consulta_menu','consulta_producto','consulta_disponibilidad'];
  const uuid=n=>`00000000-0000-4000-8000-${String(n).padStart(12,'0')}`;
  const demo=[]; const inter=[];
  for(let i=1;i<=6;i++){
    const campus=1+(i-1)%2;
    const comun={fecha_hora_utc:new Date(Date.UTC(2026,10,30,15,0,i)),tipo_evento:tipos[(i-1)%3],duracion_ms:NumberInt(100*i),resultado:i===6?'error':'ok'};
    demo.push({...comun,id_evento:NumberInt(i),id_campus:NumberInt(campus),id_establecimiento:NumberInt(campus*10),id_producto:NumberInt(campus===1?1+(Math.floor((i-1)/2)%2):1)});
    const c=1+Math.floor((i-1)/2);
    const d={...comun,id_evento:`DAT28-${String(i).padStart(3,'0')}`,id_campus:NumberInt(c),id_cafeteria:uuid(100+c),id_establecimiento:uuid(200+c),sintetico:true};
    if(comun.tipo_evento!=='consulta_menu') d.id_producto=uuid(300+c);
    if(i%2===0) d.contexto={plataforma:'movil',filtros:{disponible:true,precio_maximo:NumberInt(100)}};
    else if(i===3) d.contexto={plataforma:'web'};
    inter.push(d);
  }
  for(const [nombre,docs] of [['eventos_consulta',demo],['eventos_interaccion',inter]]){
    verificar(lab.getCollectionNames().includes(nombre),'Ejecutar 01 primero');
    const c=lab.getCollection(nombre);
    for(const d of docs){
      const previo=c.findOne({id_evento:d.id_evento},{_id:0});
      if(previo){for(const k of Object.keys(d)) igual(EJSON.stringify(previo[k]),EJSON.stringify(d[k]),'Documento existente diferente: '+d.id_evento);igual(Object.keys(previo).sort(),Object.keys(d).sort());}
      else c.insertOne(d);
    }
    print(nombre+' total: '+c.countDocuments({})); printjson(c.find({},{_id:0}).sort({id_evento:1}).toArray());
  }
  print('P05: ejemplos sinteticos almacenados sin sobrescribir');
})();
