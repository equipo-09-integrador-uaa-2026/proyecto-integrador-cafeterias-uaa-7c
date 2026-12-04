// INT-03 - Issue #204
// Integridad del respaldo y restauracion MongoDB.

const admin = db.getSiblingDB("admin");

admin.auth(
    process.env.MONGO_INITDB_ROOT_USERNAME,
    process.env.MONGO_INITDB_ROOT_PASSWORD
);

const original = db.getSiblingDB(
    "cafeterias_uaa_analitica"
);

const restaurada = db.getSiblingDB(
    "cafeterias_int03_recovery"
);

const a = original.eventos_consulta;
const b = restaurada.eventos_consulta;

const totalA = a.countDocuments({});
const totalB = b.countDocuments({});

print("\n===== DOCUMENTOS =====");

printjson({
    original: totalA,
    restaurada: totalB,
    coinciden: totalA === totalB
});

print("\n===== INTEGRIDAD DE DATOS =====");

const hashA = original.runCommand({ dbHash: 1 });
const hashB = restaurada.runCommand({ dbHash: 1 });

const huellaA = hashA.collections.eventos_consulta;
const huellaB = hashB.collections.eventos_consulta;

printjson({
    original: huellaA,
    restaurada: huellaB,
    coinciden: huellaA === huellaB
});

print("\n===== INDICES =====");

const indicesA = a.getIndexes();
const indicesB = b.getIndexes();

printjson({
    original: indicesA,
    restaurada: indicesB
});

const normalizar = indices => JSON.stringify(
    indices.sort((x, y) => x.name.localeCompare(y.name))
);

const indicesIguales =
    normalizar(indicesA) === normalizar(indicesB);

if (
    totalA !== 100000 ||
    totalA !== totalB ||
    !huellaA ||
    huellaA !== huellaB ||
    !indicesIguales
) {
    throw new Error("Restauracion no conciliada");
}

print("\nRESTAURACION MONGODB: OK");