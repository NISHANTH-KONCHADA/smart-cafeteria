/**
 * @fileoverview Pending Orders Queue Component.
 *
 * Displays paid tokens awaiting student arrival in a two-column layout
 * (Today vs Tomorrow). Staff can mark tokens as ARRIVED from this view.
 * Polls the backend every 10 seconds for real-time updates.
 * Clicking a token opens the TokenDetailModal for full order details.
 *
 * @module PendingQueue
 */
import React, { useState, useEffect } from 'react';
import { CheckCircle } from 'lucide-react';
import * as api from '../api';
import TokenDetailModal from './TokenDetailModal';

const PendingQueue: React.FC = () => {
    const [tokens, setTokens] = useState<any[]>([]);
    const [loading, setLoading] = useState(true);
    const [selectedToken, setSelectedToken] = useState<any | null>(null);

    const fetchPending = async () => {
        try {
            const data = await api.getPendingTokens();
            setTokens(data);
        } catch (err) {
            console.error("Fetch pending failed", err);
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        fetchPending();
        const interval = setInterval(fetchPending, 10000); // 10s poll
        return () => clearInterval(interval);
    }, []);

    const handleArrive = async (e: React.MouseEvent, id: number) => {
        e.stopPropagation();
        try {
            await api.markArrived(id);
            fetchPending(); // Remove from list
        } catch (err: any) {
            const msg = err.response?.data?.detail || "Failed to mark arrived";
            alert(msg);
        }
    };


    // Helper to get YYYY-MM-DD
    const toDateString = (date: Date) => {
        const offset = date.getTimezoneOffset() * 60000;
        return new Date(date.getTime() - offset).toISOString().split('T')[0];
    };

    const today = new Date();
    const tomorrow = new Date(today);
    tomorrow.setDate(tomorrow.getDate() + 1);

    const todayStr = toDateString(today);
    const tomorrowStr = toDateString(tomorrow);

    const todayTokens = tokens.filter(t => {
        const slotDate = t.order?.slot?.date ? String(t.order.slot.date) : '';
        return slotDate === todayStr;
    });

    const tomorrowTokens = tokens.filter(t => {
        const slotDate = t.order?.slot?.date ? String(t.order.slot.date) : '';
        return slotDate === tomorrowStr;
    });

    // Fallback for others? Maybe just show them in separate list or assume only today/tomorrow active.
    // User asked for 2 columns specifically. Let's stick to that. 
    // Any past tokens should ideally be expired/no-show. Future ones might exist.
    // Let's add a "Future" section if needed, or just focus on Today/Tomorrow as requested.

    const renderTokenCard = (token: any) => (
        <div
            key={token.id}
            className="glass-card list-item"
            style={{
                display: 'flex',
                flexDirection: 'column',
                gap: '0.75rem',
                marginBottom: '1rem',
                cursor: 'pointer',
                transition: 'all 0.2s ease',
                padding: '1.25rem',
                border: '1px solid var(--surface-border)',
                position: 'relative',
                overflow: 'hidden'
            }}
            onClick={() => setSelectedToken(token)}
        >
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', width: '100%' }}>
                <div>
                    <h4 style={{
                        margin: 0,
                        fontSize: '1.4rem',
                        fontWeight: 900,
                        color: 'var(--primary)',
                        textShadow: '0 0 10px rgba(139, 0, 55, 0.3)'
                    }}>{token.token_number}</h4>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '6px', marginTop: '4px' }}>
                        <span style={{ fontSize: '0.75rem', opacity: 0.6, fontWeight: 'bold', textTransform: 'uppercase', letterSpacing: '0.5px' }}>
                            {token.order?.slot?.start_time ? token.order.slot.start_time.substring(0, 5) : 'Any'} -
                            {token.order?.slot?.end_time ? token.order.slot.end_time.substring(0, 5) : 'Time'}
                        </span>
                    </div>
                </div>
                <button
                    className="btn btn-primary"
                    style={{
                        background: 'var(--primary)',
                        padding: '0.5rem 1rem',
                        fontSize: '0.75rem',
                        fontWeight: 'bold',
                        borderRadius: '8px',
                        boxShadow: '0 4px 12px rgba(139, 0, 55, 0.2)'
                    }}
                    onClick={(e) => handleArrive(e, token.id)}
                >
                    MARK ARRIVED
                </button>
            </div>

            <div className="items-preview" style={{
                fontSize: '0.85rem',
                marginTop: '0.5rem',
                background: 'var(--surface-alt)',
                padding: '10px 12px',
                borderRadius: '8px',
                border: '1px solid var(--surface-border)'
            }}>
                {(token.order?.order_items || token.order?.items || []).map((item: any) => (
                    <div key={item.id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '4px', gap: '8px' }}>
                        <span style={{ fontWeight: 500, color: 'var(--text)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                            {item.quantity}× {item.menu_item?.name || item.menu_item_name}
                        </span>
                        <span style={{ fontWeight: 700, color: 'var(--text-muted)', whiteSpace: 'nowrap' }}>
                            ₹{(Number(item.price_at_order || 0) * item.quantity).toFixed(0)}
                        </span>
                    </div>
                ))}
                {token.order?.total_amount != null && (
                    <div style={{
                        display: 'flex', justifyContent: 'space-between',
                        marginTop: '6px', paddingTop: '6px',
                        borderTop: '1px dashed var(--surface-border-strong)',
                        fontWeight: 800, color: 'var(--primary)'
                    }}>
                        <span>Total</span>
                        <span>₹{Number(token.order.total_amount).toFixed(0)}</span>
                    </div>
                )}
            </div>
        </div>
    );

    return (
        <div className="queue-container animate-fade-in" style={{ height: '100vh', display: 'flex', flexDirection: 'column' }}>
            <div className="queue-header">
                <h2>Pending Orders</h2>
                <p>Waiting for students to arrive/scan QR</p>
            </div>

            {loading ? (
                <p>Loading...</p>
            ) : tokens.length === 0 ? (
                <div className="empty-state">
                    <CheckCircle size={48} className="text-secondary" />
                    <p>No pending orders.</p>
                </div>
            ) : (
                <div className="pending-columns" style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '2rem', flex: 1, overflow: 'hidden' }}>

                    {/* TODAY COLUMN */}
                    <div className="column-today" style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
                        <h3 style={{
                            fontSize: '1.2rem',
                            borderBottom: '2px solid #22c55e',
                            paddingBottom: '0.5rem',
                            marginBottom: '1rem',
                            display: 'flex',
                            justifyContent: 'space-between'
                        }}>
                            <span>TODAY ({today.toLocaleDateString([], { weekday: 'short', month: 'short', day: 'numeric' })})</span>
                            <span style={{ fontSize: '0.9rem', background: 'var(--success-soft)', color: 'var(--success)', padding: '2px 8px', borderRadius: '12px' }}>
                                {todayTokens.length}
                            </span>
                        </h3>
                        <div className="scroll-area" style={{ flex: 1, overflowY: 'auto', paddingRight: '0.5rem' }}>
                            {todayTokens.length > 0 ? (
                                todayTokens.map(renderTokenCard)
                            ) : (
                                <p style={{ opacity: 0.5, textAlign: 'center', marginTop: '2rem' }}>No orders for today</p>
                            )}
                        </div>
                    </div>

                    {/* TOMORROW COLUMN */}
                    <div className="column-tomorrow" style={{ display: 'flex', flexDirection: 'column', height: '100%' }}>
                        <h3 style={{
                            fontSize: '1.2rem',
                            borderBottom: '2px solid #f59e0b',
                            paddingBottom: '0.5rem',
                            marginBottom: '1rem',
                            display: 'flex',
                            justifyContent: 'space-between'
                        }}>
                            <span>TOMORROW ({tomorrow.toLocaleDateString([], { weekday: 'short', month: 'short', day: 'numeric' })})</span>
                            <span style={{ fontSize: '0.9rem', background: 'var(--warning-soft)', color: 'var(--warning)', padding: '2px 8px', borderRadius: '12px' }}>
                                {tomorrowTokens.length}
                            </span>
                        </h3>
                        <div className="scroll-area" style={{ flex: 1, overflowY: 'auto', paddingRight: '0.5rem' }}>
                            {tomorrowTokens.length > 0 ? (
                                tomorrowTokens.map(renderTokenCard)
                            ) : (
                                <p style={{ opacity: 0.5, textAlign: 'center', marginTop: '2rem' }}>No orders for tomorrow</p>
                            )}
                        </div>
                    </div>

                </div>
            )}

            {selectedToken && (
                <TokenDetailModal
                    token={selectedToken}
                    onClose={() => setSelectedToken(null)}
                />
            )}
        </div>
    );
};

export default PendingQueue;
