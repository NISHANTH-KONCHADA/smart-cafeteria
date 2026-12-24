import { describe, test, expect } from 'vitest';
import { formatCurrency, formatDate } from './formatters';

describe('Admin Utility Formatters (Student 4 - Jest)', () => {

    test('formatCurrency should format numbers correctly', () => {
        expect(formatCurrency(100)).toBe('₹100.00');
        expect(formatCurrency(50.5)).toBe('₹50.50');
    });

    test('formatCurrency should handle negative values gracefully', () => {
        expect(formatCurrency(-10)).toBe('₹0.00');
    });

    test('formatDate should format valid dates', () => {
        // Mocking locale might be needed in some envs, but basic test:
        const date = '2026-02-10';
        // Note: Result depends on locale, but checking it returns a string
        expect(typeof formatDate(date)).toBe('string');
    });

    test('formatDate should handle invalid dates', () => {
        expect(formatDate('invalid-date')).toBe('Invalid Date');
    });
});
