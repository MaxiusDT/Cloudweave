const { parentPort } = require('worker_threads');

const max = 1e10;
let sum = 0;

for (let i = 0; i < max; i++) {
	sum += Math.sqrt(i);
}

parentPort.postMessage({ sum });
