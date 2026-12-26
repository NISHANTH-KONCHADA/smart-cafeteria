/**
 * @fileoverview Station Queue Component (Category-Based Serving).
 *
 * Displays arrived tokens filtered by food category (SNACKS, MAIN_COURSE,
 * BEVERAGES). Each station has a dedicated view where staff can serve
 * tokens for their category. Features accordion-style order detail expansion
 * and 5-second auto-polling for real-time updates.
 *
 * @module StationQueue
 */
import React, { useState, useEffect, useCallback } from 'react';
import { CheckCircle, ChevronDown, ChevronUp, Eye } from 'lucide-react';
import * as api from '../api';
import TokenDetailModal from './TokenDetailModal';

interface StationQueueProps {
    category: string;
    title: string;
}

const StationQueue: React.FC<StationQueueProps> = ({ category, title }) => {
    const [tokens, setTokens] = useState<any[]>([]);
    const [loading, setLoading] = useState(true);
    const [expandedTokenId, setExpandedTokenId] = useState<number | null>(null);
    const [selectedToken, setSelectedToken] = useState<any | null>(null);

    const fetchQueue = useCallback(async () => {
        try {
            const data = await api.getArrivedTokens(category);
            setTokens(data);
        } catch (err) {
            console.error("Queue fetch failed", err);
        } finally {
            setLoading(false);
        }
    }, [category]);

    useEffect(() => {
        fetchQueue();
        const interval = setInterval(fetchQueue, 5000); // Poll every 5s
        return () => clearInterval(interval);
    }, [fetchQueue]);

    const handleServe = async (e: React.MouseEvent, tokenId: number) => {
        e.stopPropagation(); // Prevent toggling accordion
        try {
            await api.serveToken(tokenId, category);
            fetchQueue(); // Refresh immediately
        } catch (err) {
            alert("Failed to serve token");
        }
    };

    const toggleExpand = (id: number) => {
        setExpandedTokenId(expandedTokenId === id ? null : id);
    };

    return (
        <div className="station-queue-container animate-fade-in">
            <div className="queue-header">
                <h2>{title}</h2>
                <span className="live-badge">{tokens.length} Pending</span>
            </div>

            {loading ? (
                <p>Loading station...</p>
            ) : tokens.length === 0 ? (
                <div className="empty-state">
                    <CheckCircle size={48} className="text-success" />
                    <p>All clear! No orders for {title}.</p>
                </div>
            ) : (
                <div className="token-grid">
                    {tokens.map((token) => (
                        <div
                            key={token.id}
                            className={`glass-card token-card ${expandedTokenId === token.id ? 'expanded' : ''}`}
                            onClick={() => toggleExpand(token.id)}
                            style={{ cursor: 'pointer', border: expandedTokenId === token.id ? '1.5px solid var(--primary)' : '' }}
                        >
                            <div className="token-card-header" style={{ display: 'flex', width: '100%', alignItems: 'center' }}>

                                {/* Token Number & Meta */}
                                <div style={{ display: 'flex', alignItems: 'center', gap: '2rem', flexWrap: 'wrap' }}>
                                    <div className="token-number">
                                        <span style={{ fontSize: '0.75rem', opacity: 0.6, textTransform: 'uppercase', letterSpacing: '1px', display: 'block', marginBottom: '4px' }}>Token</span>
                                        <h3 style={{ fontSize: '2rem', margin: 0, lineHeight: 1 }}>{token.token_number}</h3>
                                    </div>

                                    {/* Info Grid - Horizontal */}
                                    <div className="token-info-grid" style={{ display: 'flex', gap: '2rem', fontSize: '0.9rem', color: 'var(--text-muted)' }}>
                                        <div className="info-item">
                                            <span className="info-label" style={{ display: 'block', fontSize: '0.7rem', opacity: 0.5, marginBottom: '2px' }}>Dining Date</span>
                                            <span className="info-value" style={{ fontWeight: 500 }}>{token.order?.slot?.date || 'N/A'}</span>
                                        </div>
                                        <div className="info-item">
                                            <span className="info-label" style={{ display: 'block', fontSize: '0.7rem', opacity: 0.5, marginBottom: '2px' }}>Slot Time</span>
                                            <span className="info-value" style={{ fontWeight: 500 }}>
                                                {token.order?.slot?.start_time?.slice(0, 5) || 'N/A'}
                                            </span>
                                        </div>
                                        <div className="info-item">
                                            <span className="info-label" style={{ display: 'block', fontSize: '0.7rem', opacity: 0.5, marginBottom: '2px' }}>Booked At</span>
                                            <span className="info-value" style={{ fontWeight: 500 }}>
                                                {new Date(token.created_at).toLocaleString([], { month: 'short', day: 'numeric', hour: '2-digit', minute: '2-digit' })}
                                            </span>
                                        </div>
                                    </div>
                                </div>

                                {/* Action Button & Expand Arrow */}
                                <div className="token-meta" style={{ marginLeft: 'auto', display: 'flex', alignItems: 'center', gap: '1rem' }}>
                                    <button
                                        className="btn-serve"
                                        style={{ padding: '0.6rem 1rem', fontSize: '1rem', whiteSpace: 'nowrap' }}
                                        onClick={(e) => handleServe(e, token.id)}
                                    >
                                        SERVE
                                    </button>
                                    <div
                                        style={{ cursor: 'pointer', padding: '8px', opacity: 0.7, transition: '0.2s' }}
                                        onClick={(e) => { e.stopPropagation(); toggleExpand(token.id); }}
                                    >
                                        {expandedTokenId === token.id ? <ChevronUp size={20} /> : <ChevronDown size={20} />}
                                    </div>
                                </div>
                            </div>

                            {/* Accordion Content: Items */}
                            {expandedTokenId === token.id && (
                                <div className="token-details" style={{ marginTop: '1.5rem', paddingTop: '1.5rem', borderTop: '1px solid var(--surface-border)', animation: 'fade-in 0.3s' }}>
                                    <h4 style={{ fontSize: '1rem', marginBottom: '1rem', color: 'var(--text-muted)', textTransform: 'uppercase', letterSpacing: '1px' }}>Order Details</h4>

                                    <div style={{ display: 'flex', flexDirection: 'column', gap: '0.6rem' }}>
                                        {(token.order?.order_items || token.order?.items || [])
                                            .filter((item: any) => (item.menu_item?.category || item.menu_item_category) === category)
                                            .map((item: any) => (
                                                <div key={item.id} style={{
                                                    display: 'flex',
                                                    alignItems: 'center',
                                                    justifyContent: 'space-between',
                                                    gap: '1rem',
                                                    background: 'var(--surface-alt)',
                                                    padding: '10px 14px',
                                                    borderRadius: '8px',
                                                    border: '1px solid var(--surface-border)',
                                                    opacity: item.is_served ? 0.55 : 1,
                                                }}>
                                                    <div style={{ display: 'flex', alignItems: 'center', gap: '10px', minWidth: 0 }}>
                                                        <span style={{
                                                            background: item.is_served ? 'var(--success-soft)' : 'var(--primary)',
                                                            color: item.is_served ? 'var(--success)' : '#fff',
                                                            fontWeight: 800,
                                                            fontSize: '0.8rem',
                                                            padding: '3px 10px',
                                                            borderRadius: '8px',
                                                            flexShrink: 0,
                                                        }}>
                                                            {item.quantity}×
                                                        </span>
                                                        <span style={{ fontWeight: 600, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                                                            {item.menu_item?.name || item.menu_item_name || 'Item'}
                                                        </span>
                                                    </div>
                                                    <div style={{ display: 'flex', alignItems: 'center', gap: '10px', flexShrink: 0 }}>
                                                        {item.is_served && (
                                                            <span style={{ fontSize: '0.75rem', color: 'var(--success)', fontWeight: 700 }}>Served</span>
                                                        )}
                                                        <span style={{ fontWeight: 700, color: 'var(--text-muted)' }}>
                                                            ₹{(Number(item.price_at_order || 0) * item.quantity).toFixed(0)}
                                                        </span>
                                                    </div>
                                                </div>
                                            ))}
                                    </div>

                                    <div style={{ marginTop: '1.5rem', textAlign: 'right' }}>
                                        <button
                                            className="btn-text"
                                            style={{
                                                display: 'inline-flex',
                                                alignItems: 'center',
                                                gap: '8px',
                                                padding: '8px 16px',
                                                background: 'var(--surface-alt)',
                                                borderRadius: '6px',
                                                border: '1px solid var(--surface-border)',
                                                color: 'var(--text)',
                                                cursor: 'pointer'
                                            }}
                                            onClick={(e) => {
                                                e.stopPropagation();
                                                setSelectedToken(token);
                                            }}
                                        >
                                            <Eye size={16} /> View Full Bill
                                        </button>
                                    </div>
                                </div>
                            )}
                        </div>
                    ))}
                </div>
            )}

            {selectedToken && (
                <TokenDetailModal
                    token={selectedToken}
                    onClose={() => setSelectedToken(null)}
                />
            )}

            <style>{`
                .token-grid {
                    display: flex;
                    flex-direction: column;
                    gap: 1.5rem;
                }
                .token-card {
                    transition: all 0.2s ease;
                    padding: 1.5rem 2rem;
                    width: 100%;
                    border: 1px solid var(--surface-border);
                    background: var(--surface);
                }
                .token-card-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    padding-bottom: 0.5rem;
                    border-bottom: 1px solid var(--surface-border);
                }
                .token-number h3 {
                    margin: 0;
                    color: var(--primary);
                }
                .info-label {
                    display: block;
                    font-size: 0.7rem;
                    opacity: 0.5;
                    margin-bottom: 2px;
                }
                .info-value {
                    color: var(--text);
                    font-weight: 500;
                }
                .btn-serve {
                    background: var(--success);
                    color: white;
                    border: none;
                    padding: 0.5rem 1.2rem;
                    border-radius: 8px;
                    font-weight: bold;
                    cursor: pointer;
                    transition: transform 0.1s;
                    box-shadow: 0 4px 12px rgba(21, 128, 61, 0.25);
                }
                .btn-serve:hover {
                    transform: scale(1.05);
                    background: #166534;
                }
                .live-badge {
                    background: var(--surface-alt);
                    color: var(--text-muted);
                    padding: 4px 12px;
                    border-radius: 20px;
                    font-size: 0.85rem;
                    border: 1px solid var(--surface-border);
                }
                .queue-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    margin-bottom: 2rem;
                }
            `}</style>
        </div>
    );
};

export default StationQueue;
