const lab = db.getSiblingDB("cafeterias_dat21_lab");
const c = lab.eventos_sinteticos;

print("===== DAT-21: INTEGRIDAD MONGODB =====");

const total = c.countDocuments();

print("Documentos: " + total);

if (total !== 100000) {
    throw Error("Cantidad incorrecta de documentos.");
}

print("\n===== DISTRIBUCION POR CAMPUS =====");

const distribucion = c.aggregate([
    {
        $group: {
            _id: "$id_campus",
            registros: { $sum: 1 }
        }
    },
    { $sort: { _id: 1 } }
]).toArray();

printjson(distribucion);

const esperados = {
    1: 33334,
    2: 33333,
    3: 33333
};

if (distribucion.length !== 3) {
    throw Error("Cantidad incorrecta de campus.");
}

for (const fila of distribucion) {
    if (fila.registros !== esperados[fila._id]) {
        throw Error("Distribucion incorrecta.");
    }
}

print("\n===== IDENTIFICADORES DUPLICADOS =====");

const duplicados = c.aggregate([
    {
        $group: {
            _id: "$id_evento",
            cantidad: { $sum: 1 }
        }
    },
    { $match: { cantidad: { $gt: 1 } } },
    { $count: "duplicados" }
]).toArray();

printjson(duplicados);

if (duplicados.length !== 0) {
    throw Error("Existen duplicados.");
}

print("\n===== INTERVALO DE IDENTIFICADORES =====");

const intervalo = c.aggregate([
    {
        $group: {
            _id: null,
            minimo: { $min: "$id_evento" },
            maximo: { $max: "$id_evento" }
        }
    }
]).toArray()[0];

printjson(intervalo);

if (intervalo.minimo !== 1 || intervalo.maximo !== 100000) {
    throw Error("Intervalo incorrecto.");
}

print("\n===== CAMPUS INCORRECTOS =====");

const incorrectos = c.countDocuments({
    $expr: {
        $ne: [
            "$id_campus",
            {
                $add: [
                    1,
                    {
                        $mod: [
                            { $subtract: ["$id_evento", 1] },
                            3
                        ]
                    }
                ]
            }
        ]
    }
});

print(incorrectos);

if (incorrectos !== 0) {
    throw Error("Existen campus incorrectos.");
}

print("\n===== INDICES =====");

const indices = c.getIndexes();

printjson(indices);

if (indices.length !== 3) {
    throw Error("Cantidad incorrecta de indices.");
}

if (!indices.some(i => i.name === "id_evento_1" && i.unique)) {
    throw Error("No existe el indice unico esperado.");
}

print("\n===== VALIDACION INTERNA =====");

const validacion = c.validate({ full: true });

printjson({
    valid: validacion.valid,
    nrecords: validacion.nrecords,
    nIndexes: validacion.nIndexes,
    errors: validacion.errors,
    warnings: validacion.warnings
});

if (!validacion.valid) {
    throw Error("La coleccion no es valida.");
}

print("\n===== CONSERVACION DAT-30 =====");

const historicos = db.getSiblingDB("cafeterias_dat30_lab")
    .eventos_sinteticos.countDocuments();

print("Documentos DAT-30: " + historicos);

if (historicos !== 100000) {
    throw Error("Conteo historico DAT-30 incorrecto.");
}

print("\nRESULTADO: APROBADO");