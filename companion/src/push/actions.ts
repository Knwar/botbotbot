import { HttpProblem } from '../http/errors.ts';
import type { ItemResolver } from '../inbox/resolver.ts';
import type { ActionChoice, ActionTokenStore } from './tokens.ts';

/** What answering an item through the inbox resolver (§6, card C6) comes to. */
export type ResolveOutcome = 'applied' | 'already_resolved' | 'expired' | 'unanswerable';

/**
 * The inbox resolver as the action route sees it. C6's resolver implements it:
 * it checks the item is pending and not expired, calls Hermes on the item's
 * `answer_route`, and records the audit entry with `resolved_by_device` =
 * `deviceId`. It throws (an HttpProblem such as 503 `hermes_busy`) when it
 * could not tell the outcome; the press is then not applied and not queued.
 */
export interface ActionResolver {
  resolveAction(req: { inboxItemId: string; choice: ActionChoice; deviceId: string }): Promise<ResolveOutcome>;
}

/**
 * The action route over the one inbox resolver (ADR 3). A token is bound to
 * one device, item and choice and issued only to devices with `approve`, so
 * the answer is made with `canApprove`. Outcomes a press can name become
 * outcomes; anything else (503 hermes_busy, 502, 404) is thrown and the
 * token pair is given back.
 */
export function inboxActionResolver(resolver: ItemResolver): ActionResolver {
  return {
    async resolveAction({ inboxItemId, choice, deviceId }) {
      try {
        await resolver.resolve(inboxItemId, { choice }, { deviceId, canApprove: true });
        return 'applied';
      } catch (err) {
        if (err instanceof HttpProblem) {
          if (err.status === 409) return 'already_resolved';
          if (err.status === 410) return 'expired';
          if (err.status === 422) return 'unanswerable';
        }
        throw err;
      }
    },
  };
}

/** No resolver given: no button can be applied. */
export const unavailableResolver: ActionResolver = {
  resolveAction: () => Promise.reject(new HttpProblem(503, 'resolver_unavailable', 'the inbox resolver is not available')),
};

export type ActionOutcome = 'applied' | 'already_resolved' | 'expired';

export class ActionService {
  private readonly tokens: ActionTokenStore;
  private readonly resolver: ActionResolver;

  constructor(tokens: ActionTokenStore, resolver: ActionResolver) {
    this.tokens = tokens;
    this.resolver = resolver;
  }

  /**
   * A button press. The choice comes from the token alone, never from the
   * request: a token for "Allow once" cannot deny, and neither can say
   * "always". The token is spent before Hermes is called, so a second press
   * of either button gets `already_resolved` without reaching Hermes; if
   * the resolver fails without an outcome, the pair is given back.
   *
   * Throws HttpProblem 404 `action_token_invalid` (unknown token or revoked
   * device) and 422 `unanswerable`; anything the resolver throws.
   */
  async redeem(token: string): Promise<ActionOutcome> {
    const claim = this.tokens.claim(token);
    if (!claim.ok) {
      if (claim.reason === 'unknown') throw new HttpProblem(404, 'action_token_invalid', 'this action link is not valid');
      return claim.reason === 'used' ? 'already_resolved' : 'expired';
    }
    let outcome: ResolveOutcome;
    try {
      outcome = await this.resolver.resolveAction({ inboxItemId: claim.inboxItemId, choice: claim.choice, deviceId: claim.deviceId });
    } catch (err) {
      this.tokens.release(claim.deviceId, claim.inboxItemId, claim.claimedAt);
      throw err;
    }
    // Answered, one way or another: no other device's token for it works either.
    this.tokens.spendAll(claim.inboxItemId);
    if (outcome === 'unanswerable') throw new HttpProblem(422, 'unanswerable', 'this item cannot be answered from a notification');
    return outcome;
  }
}
