/** The companion's API major version, matching `info.version` in openapi/companion.v1.yaml. */
export const API_MAJOR = 1;

export function apiBasePath(major: number = API_MAJOR): string {
  if (!Number.isInteger(major) || major < 1) {
    throw new RangeError(`invalid API major version: ${String(major)}`);
  }
  return `/v${String(major)}`;
}
