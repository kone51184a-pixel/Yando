// Libère les ports des émulateurs Firebase quand des processus Java d'un ancien test sont restés ouverts
// (arrêt raté sous Windows). Ne touche QU'AUX processus java sur ces ports. Lancé avant "npm run test:emulator".
const { execSync } = require("node:child_process");

const PORTS = [4000, 4400, 4500, 5001, 8085, 9000, 9099, 9150];

function pidsOnPorts() {
  const out = execSync("netstat -ano -p tcp", { encoding: "utf8" });
  const pids = new Set();
  for (const line of out.split(/\r?\n/)) {
    const cols = line.trim().split(/\s+/);
    if (cols.length < 5 || cols[3] !== "LISTENING") continue;
    const port = Number(cols[1].split(":").pop());
    if (PORTS.includes(port)) pids.add(cols[4]);
  }
  return [...pids];
}

function isJava(pid) {
  try {
    const out = execSync(`tasklist /FI "PID eq ${pid}" /FO CSV /NH`, { encoding: "utf8" });
    return /^"java(w)?\.exe"/i.test(out.trim());
  } catch {
    return false;
  }
}

if (process.platform !== "win32") process.exit(0); // sur Mac/Linux l'arrêt fonctionne normalement
for (const pid of pidsOnPorts()) {
  if (!isJava(pid)) {
    console.warn(`Port occupé par le processus ${pid} (pas Java) : je n'y touche pas.`);
    continue;
  }
  execSync(`taskkill /PID ${pid} /F`, { stdio: "ignore" });
  console.log(`Émulateur resté ouvert arrêté (PID ${pid}).`);
}
