// Spike S1 entry point, run by deploy/test/run-spikes.sh inside the spike-runner
// container. S1_EXPECT=bug runs the pre-#98728 check (deploy/test/s1-prefix.sh).
// Exit 0: fixed mode, approvals resume and time out as specified; bug mode,
// the bug was reproduced. Findings: $SPIKE_OUT/s1/results.{json,md}, fixtures/*.sse.
import { readEnv } from '../lib/hermes.ts';
import { runS1 } from './spike.ts';

const mode = process.env.S1_EXPECT === 'bug' ? 'bug' : 'fixed';
const result = await runS1(readEnv(), { mode });
console.log(`[s1] ${mode} mode: ${result.pass ? 'PASS' : 'FAIL'}${result.tested ? ` tested=${JSON.stringify(result.tested)}` : ''}`);
process.exit(result.pass ? 0 : 1);
