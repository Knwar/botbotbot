import type { RunFrame } from './types.ts';

/** A dispatched SSE message (WHATWG event-stream rules). */
export interface SseMessage {
  event: string;
  data: string;
  /** The `id:` of this message, or null when it had none. */
  id: string | null;
}

/**
 * Incremental text/event-stream parser: feed it chunks as they arrive (lines
 * may be split anywhere, CRLF/LF/CR all end a line), get whole messages back.
 * Comments and `retry:` are ignored; a message without data is not dispatched.
 */
export class SseParser {
  private buf = '';
  private event = '';
  private data: string[] = [];
  private id: string | null = null;
  private sawCr = false;

  feed(chunk: string): SseMessage[] {
    const out: SseMessage[] = [];
    let text = chunk;
    // A CR at the end of the last chunk may be followed by this chunk's LF.
    if (this.sawCr && text.startsWith('\n')) text = text.slice(1);
    this.sawCr = false;
    this.buf += text;
    let start = 0;
    for (let i = 0; i < this.buf.length; i++) {
      const c = this.buf[i];
      if (c !== '\n' && c !== '\r') continue;
      const line = this.buf.slice(start, i);
      if (c === '\r') {
        if (i + 1 < this.buf.length) {
          if (this.buf[i + 1] === '\n') i++;
        } else {
          this.sawCr = true;
        }
      }
      start = i + 1;
      const msg = this.line(line);
      if (msg !== null) out.push(msg);
    }
    this.buf = this.buf.slice(start);
    return out;
  }

  private line(line: string): SseMessage | null {
    if (line === '') {
      const msg = this.data.length > 0 ? { event: this.event === '' ? 'message' : this.event, data: this.data.join('\n'), id: this.id } : null;
      this.event = '';
      this.data = [];
      this.id = null;
      return msg;
    }
    if (line.startsWith(':')) return null;
    const colon = line.indexOf(':');
    const field = colon === -1 ? line : line.slice(0, colon);
    let value = colon === -1 ? '' : line.slice(colon + 1);
    if (value.startsWith(' ')) value = value.slice(1);
    if (field === 'event') this.event = value;
    else if (field === 'data') this.data.push(value);
    else if (field === 'id' && !value.includes('\0')) this.id = value;
    return null;
  }
}

/** One frame as SSE text for the app's run stream. */
export function formatSse(frame: RunFrame): string {
  const data = frame.data.split(/\r\n|\r|\n/).map((l) => `data: ${l}\n`).join('');
  return `id: ${String(frame.id)}\nevent: ${frame.event}\n${data}\n`;
}
