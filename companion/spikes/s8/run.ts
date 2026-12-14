// Spike S8 entry point, run by deploy/test/run-spikes.sh inside the spike-runner
// container: `node s8/run.ts` (phase before), then, when $SPIKE_OUT/s8/needs-restart
// exists, the runner restarts Hermes and calls `node s8/run.ts after`.
// Exit 0 when every question so far is answered yes or no (not "unknown").
import { readEnv } from '../lib/hermes.ts';
import { runS8 } from './spike.ts';

const phase = process.argv[2] === 'after' ? 'after' : 'before';
const result = await runS8(readEnv(), { phase });
console.log(`[s8] phase ${phase}: ${result.pass ? 'PASS' : 'FAIL'} runsHonourSessionId=${String(result.runsHonourSessionId)}${result.needsRestart ? ' (needs a gateway restart)' : ''}`);
process.exit(result.pass ? 0 : 1);
