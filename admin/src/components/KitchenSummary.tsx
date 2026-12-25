/**
 * @fileoverview Kitchen Preparation Summary Component.
 *
 * Aggregates all pending order items by name and displays total preparation
 * quantities in a two-column layout (Today vs Tomorrow). Helps kitchen staff
 * see how much of each item needs to be prepared at a glance.
 *
 * @module KitchenSummary
 */
import React from 'react';
import { ChefHat } from 'lucide-react';

interface KitchenSummaryProps {
    tokens: any[];
}

const KitchenSummary: React.FC<KitchenSummaryProps> = ({ tokens }) => {
    // 1. Helper to get YYYY-MM-DD
    const toDateString = (date: Date) => {
        const offset = date.getTimezoneOffset() * 60000;
        return new Date(date.getTime() - offset).toISOString().split('T')[0];
    };

    const today = new Date();
    const tomorrow = new Date(today);
    tomorrow.setDate(tomorrow.getDate() + 1);

    const todayStr = toDateString(today);
    const tomorrowStr = toDateString(tomorrow);

    const todayCounts: Record<string, number> = {};
    const tomorrowCounts: Record<string, number> = {};

    tokens.forEach(token => {
        const slotDate = token.order?.slot?.date;
        const items = token.order?.order_items || token.order?.items || [];

        items.forEach((item: any) => {
            if (!item.is_served) {
                const name = item.menu_item?.name || item.menu_item_name || 'Unknown Item';
                if (slotDate === todayStr) {
                    todayCounts[name] = (todayCounts[name] || 0) + item.quantity;
                } else if (slotDate === tomorrowStr) {
                    tomorrowCounts[name] = (tomorrowCounts[name] || 0) + item.quantity;
                }
            }
        });
    });

    const hasToday = Object.keys(todayCounts).length > 0;
    const hasTomorrow = Object.keys(tomorrowCounts).length > 0;

    if (!hasToday && !hasTomorrow) return null;

    const renderGrid = (counts: Record<string, number>) => (
        <div className="summary-grid">
            {Object.entries(counts).map(([name, count]) => (
                <div key={name} className="summary-item">
                    <span className="item-name">{name}</span>
                    <span className="item-count">{count}x</span>
                </div>
            ))}
        </div>
    );

    return (
        <div className="kitchen-summary-box glass-card">
            <div className="summary-header">
                <ChefHat size={20} className="text-accent" />
                <h3>Kitchen Prep Summary</h3>
                <span className="badge">{tokens.length} Active Orders</span>
            </div>

            <div className="summary-columns">
                {/* Today Column */}
                <div className="summary-column">
                    <h4 className="column-title">Today ({new Date().toLocaleDateString(undefined, { weekday: 'short', month: 'short', day: 'numeric' })})</h4>
                    {hasToday ? renderGrid(todayCounts) : <p className="empty-text">No items for today</p>}
                </div>

                {/* Tomorrow Column */}
                <div className="summary-column">
                    <h4 className="column-title">Tomorrow ({tomorrow.toLocaleDateString(undefined, { weekday: 'short', month: 'short', day: 'numeric' })})</h4>
                    {hasTomorrow ? renderGrid(tomorrowCounts) : <p className="empty-text">No items for tomorrow</p>}
                </div>
            </div>

            <style>{`
                .kitchen-summary-box {
                    margin-top: 1.5rem;
                    background: var(--surface);
                    border: 1px solid var(--surface-border);
                    border-radius: var(--radius-lg);
                    padding: 1.25rem 1.5rem;
                }
                .summary-header {
                    display: flex;
                    align-items: center;
                    gap: 10px;
                    margin-bottom: 1.25rem;
                    padding-bottom: 0.9rem;
                    border-bottom: 1px solid var(--surface-border);
                }
                .summary-columns {
                    display: grid;
                    grid-template-columns: 1fr 1fr;
                    gap: 2rem;
                }
                .column-title {
                    margin-bottom: 0.75rem;
                    color: var(--text-muted);
                    font-size: 0.78rem;
                    font-weight: 500;
                    letter-spacing: 0.02em;
                    padding-bottom: 0.5rem;
                    border-bottom: 1px solid var(--surface-border);
                }
                .summary-grid {
                    display: grid;
                    grid-template-columns: repeat(auto-fill, minmax(140px, 1fr));
                    gap: 0.8rem;
                }
                .summary-item {
                    display: flex;
                    justify-content: space-between;
                    background: var(--surface-alt);
                    padding: 8px 12px;
                    border-radius: 6px;
                    border: 1px solid var(--surface-border);
                    color: var(--text);
                }
                .item-count {
                    font-weight: bold;
                    color: var(--warning);
                }
                .empty-text {
                    opacity: 0.6;
                    font-style: italic;
                    font-size: 0.9rem;
                    color: var(--text-muted);
                }
                .badge {
                    font-size: 0.75rem;
                    background: var(--surface);
                    border: 1px solid var(--surface-border);
                    color: var(--text-muted);
                    padding: 2px 8px;
                    border-radius: 12px;
                    margin-left: auto;
                }
                @media (max-width: 768px) {
                    .summary-columns {
                        grid-template-columns: 1fr;
                        gap: 1.5rem;
                    }
                }
            `}</style>
        </div>
    );
};

export default KitchenSummary;
