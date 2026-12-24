/**
 * Student 4: Varshini - Live Queue Count Testing (vitest)
 * Tests for src/utils/liveCount.ts (reducer logic for queue management)
 */

import { describe, test, expect } from 'vitest';
import { liveCountReducer, initialLiveCountState } from './liveCount';

describe('Admin Live Count Logic (Student 4 - Vitest)', () => {

    test('increment count on ARRIVED action', () => {
        const state = { total: 5, history: [] };
        const action = { type: 'ARRIVED' as const };

        const newState = liveCountReducer(state, action);

        expect(newState.total).toBe(6);
        expect(newState.history.length).toBe(1);
        expect(newState.history[0]).toContain('Token Arrived');
    });

    test('no decrement on SERVED action (customer still dining)', () => {
        const state = { total: 10, history: [] };
        const action = { type: 'SERVED' as const };

        const newState = liveCountReducer(state, action);

        expect(newState.total).toBe(10); // Should stay the same
        expect(newState.history.length).toBe(1);
        expect(newState.history[0]).toContain('Served marked');
    });

    test('decrement count on DINING_COMPLETED action', () => {
        const state = { total: 8, history: [] };
        const action = { type: 'DINING_COMPLETED' as const };

        const newState = liveCountReducer(state, action);

        expect(newState.total).toBe(7);
        expect(newState.history.length).toBe(1);
        expect(newState.history[0]).toContain('Dining Completed');
    });

    test('reset to initial state on RESET action', () => {
        const state = { total: 15, history: ['Event 1', 'Event 2'] };
        const action = { type: 'RESET' as const };

        const newState = liveCountReducer(state, action);

        expect(newState.total).toBe(0);
        expect(newState.history).toEqual([]);
        expect(newState).toEqual(initialLiveCountState);
    });
});
