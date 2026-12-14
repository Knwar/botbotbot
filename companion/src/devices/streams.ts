/**
 * The long-lived responses (SSE) each device holds open, so revoking a device
 * closes them at once (§4). Stream handlers register with `open` and call the
 * returned function when the stream ends on its own.
 *
 * A revoke made by the CLI writes the database from another process; `watch`
 * polls for those while any stream is open and closes them within one interval.
 */
export class StreamRegistry {
  private readonly byDevice = new Map<string, Set<() => void>>();
  private timer: NodeJS.Timeout | undefined;

  open(deviceId: string, close: () => void): () => void {
    let set = this.byDevice.get(deviceId);
    if (set === undefined) {
      set = new Set();
      this.byDevice.set(deviceId, set);
    }
    set.add(close);
    return () => {
      const s = this.byDevice.get(deviceId);
      if (s === undefined) return;
      s.delete(close);
      if (s.size === 0) this.byDevice.delete(deviceId);
    };
  }

  /** Closes every stream of the device; returns how many were open. */
  closeDevice(deviceId: string): number {
    const set = this.byDevice.get(deviceId);
    if (set === undefined) return 0;
    this.byDevice.delete(deviceId);
    for (const close of set) {
      try {
        close();
      } catch {
        // A stream that fails to close is already gone.
      }
    }
    return set.size;
  }

  count(deviceId?: string): number {
    if (deviceId !== undefined) return this.byDevice.get(deviceId)?.size ?? 0;
    let n = 0;
    for (const s of this.byDevice.values()) n += s.size;
    return n;
  }

  devices(): string[] {
    return [...this.byDevice.keys()];
  }

  /** Every `intervalMs`, closes the streams of devices `revoked` reports. */
  watch(revoked: (ids: string[]) => string[], intervalMs = 2000): void {
    this.unwatch();
    this.timer = setInterval(() => {
      const ids = this.devices();
      if (ids.length === 0) return;
      for (const id of revoked(ids)) this.closeDevice(id);
    }, intervalMs);
    this.timer.unref();
  }

  unwatch(): void {
    if (this.timer !== undefined) clearInterval(this.timer);
    this.timer = undefined;
  }

  closeAll(): void {
    for (const id of this.devices()) this.closeDevice(id);
  }
}
