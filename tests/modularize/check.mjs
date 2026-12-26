// node check.mjs DIR: runs the program several times in one process, whose
// finished instances are not kept alive
import { createRequire } from 'node:module';
import path from 'node:path';
import v8 from 'node:v8';
import vm from 'node:vm';

const create = createRequire(import.meta.url)(path.resolve(process.argv[2], 'md.js'));
const instances = [];
for (let i = 0; i < 5; i++) {
  const lines = [];
  await new Promise((exited) => {
    create({ print: (s) => lines.push(s), onExit: exited }).then((m) => instances.push(new WeakRef(m)));
  });
  console.log(lines.join('\n'));
}
console.log(`${process.listenerCount('uncaughtException')} uncaughtException listener`);
v8.setFlagsFromString('--expose-gc');
const gc = vm.runInNewContext('gc');
for (let i = 0; i < 5; i++) {
  await new Promise((r) => setTimeout(r, 20));
  gc();
}
console.log(`${instances.filter((r) => r.deref()).length} instances alive`);
