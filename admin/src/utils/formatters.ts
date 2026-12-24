/**
 * Utility functions for formatting.
 * (Target for Student 4 - Jest Testing)
 */

export const formatCurrency = (amount: number): string => {
    if (amount < 0) return "₹0.00";
    return `₹${amount.toFixed(2)}`;
};

export const formatDate = (dateString: string): string => {
    const date = new Date(dateString);
    if (isNaN(date.getTime())) return "Invalid Date";
    return date.toLocaleDateString("en-IN");
};
