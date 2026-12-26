/**
 * Sample read-only analytics payloads used when visitors explore the
 * Smart Cafeteria Admin Panel in Demo Mode (`localStorage.admin_demo === 'true'`).
 */

const fmtDate = (daysOffset: number): string => {
    const d = new Date(Date.now() + daysOffset * 86400000);
    return d.toISOString().split('T')[0];
};

export const getDemoAnalyticsSummary = () => {
    const daily = [
        { date: fmtDate(-6), revenue: 14250, orders: 128 },
        { date: fmtDate(-5), revenue: 16800, orders: 151 },
        { date: fmtDate(-4), revenue: 13400, orders: 119 },
        { date: fmtDate(-3), revenue: 18950, orders: 174 },
        { date: fmtDate(-2), revenue: 17600, orders: 160 },
        { date: fmtDate(-1), revenue: 20100, orders: 184 },
        { date: fmtDate(0), revenue: 11420, orders: 102 },
    ];
    const total_revenue = daily.reduce((s, d) => s + d.revenue, 0);
    const total_orders = daily.reduce((s, d) => s + d.orders, 0);
    return { total_revenue, total_orders, daily_revenue: daily };
};

export const getDemoForecasting = () => ({
    forecast: [
        { date: fmtDate(1), predicted_orders: 168 },
        { date: fmtDate(2), predicted_orders: 154 },
        { date: fmtDate(3), predicted_orders: 179 },
        { date: fmtDate(4), predicted_orders: 192 },
        { date: fmtDate(5), predicted_orders: 161 },
        { date: fmtDate(6), predicted_orders: 143 },
        { date: fmtDate(7), predicted_orders: 171 },
    ],
});

export const getDemoDemandForecast = (targetDate?: string) => ({
    date: targetDate || fmtDate(1),
    weather: { condition: 'Partly Cloudy', temp_c: 29, is_rainy: false, is_hot: false, is_cold: false },
    total_predicted_orders: 642,
    slots: [
        {
            slot_key: 'BK',
            slot_label: 'Breakfast',
            slot_time: '07:30 – 10:00',
            items: [
                { item_id: 1, item_name: 'Masala Dosa', category: 'MAIN_COURSE', predicted_qty: 68, buffer_qty: 7, prepare_qty: 75 },
                { item_id: 2, item_name: 'Idli Vada', category: 'SNACKS', predicted_qty: 52, buffer_qty: 6, prepare_qty: 58 },
                { item_id: 3, item_name: 'Filter Coffee', category: 'BEVERAGES', predicted_qty: 84, buffer_qty: 9, prepare_qty: 93 },
            ],
        },
        {
            slot_key: 'LN',
            slot_label: 'Lunch',
            slot_time: '12:00 – 14:30',
            items: [
                { item_id: 4, item_name: 'Veg Biryani', category: 'MAIN_COURSE', predicted_qty: 96, buffer_qty: 10, prepare_qty: 106 },
                { item_id: 5, item_name: 'South Indian Meals', category: 'MAIN_COURSE', predicted_qty: 74, buffer_qty: 8, prepare_qty: 82 },
                { item_id: 6, item_name: 'Fresh Lime Soda', category: 'BEVERAGES', predicted_qty: 64, buffer_qty: 7, prepare_qty: 71 },
            ],
        },
        {
            slot_key: 'SN',
            slot_label: 'Snacks',
            slot_time: '16:00 – 17:30',
            items: [
                { item_id: 7, item_name: 'Samosa', category: 'SNACKS', predicted_qty: 78, buffer_qty: 8, prepare_qty: 86 },
                { item_id: 8, item_name: 'Veg Puff', category: 'SNACKS', predicted_qty: 49, buffer_qty: 5, prepare_qty: 54 },
                { item_id: 9, item_name: 'Masala Tea', category: 'BEVERAGES', predicted_qty: 77, buffer_qty: 8, prepare_qty: 85 },
            ],
        },
        {
            slot_key: 'DN',
            slot_label: 'Dinner',
            slot_time: '19:00 – 21:00',
            items: [
                { item_id: 10, item_name: 'Paneer Paratha', category: 'MAIN_COURSE', predicted_qty: 45, buffer_qty: 5, prepare_qty: 50 },
                { item_id: 11, item_name: 'Veg Fried Rice', category: 'MAIN_COURSE', predicted_qty: 58, buffer_qty: 6, prepare_qty: 64 },
                { item_id: 12, item_name: 'Cold Coffee', category: 'BEVERAGES', predicted_qty: 31, buffer_qty: 4, prepare_qty: 35 },
            ],
        },
    ],
});

export const getDemoAccuracyReport = (days: number) => ({
    days,
    overall_accuracy_pct: 87.4,
    items: [
        { item_name: 'Masala Dosa', predicted: 470, actual: 492, accuracy_pct: 95.5 },
        { item_name: 'Filter Coffee', predicted: 585, actual: 560, accuracy_pct: 95.7 },
        { item_name: 'Veg Biryani', predicted: 660, actual: 615, accuracy_pct: 93.2 },
        { item_name: 'Samosa', predicted: 540, actual: 486, accuracy_pct: 90.0 },
        { item_name: 'Idli Vada', predicted: 365, actual: 320, accuracy_pct: 87.7 },
        { item_name: 'Fresh Lime Soda', predicted: 440, actual: 378, accuracy_pct: 85.9 },
        { item_name: 'Veg Fried Rice', predicted: 390, actual: 325, accuracy_pct: 83.3 },
        { item_name: 'Paneer Paratha', predicted: 310, actual: 242, accuracy_pct: 78.1 },
    ],
});
