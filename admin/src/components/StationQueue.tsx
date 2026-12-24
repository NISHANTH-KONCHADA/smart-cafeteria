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
import React, { useState, useEffect } from 'react';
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

    const fetchQueue = async () => {
        try {
            const data = await api.getArrivedTokens(category);
            setTokens(data);
        } catch (err) {
            console.error("Queue fetch failed", err);
        } finally {
            setLoading(false);
        }
    };

    useEffect(() => {
        fetchQueue();
        const interval = setInterval(fetchQueue, 5000); // Poll every 5s
        return () => clearInterval(interval);
    }, [category]);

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
                            style={{ cursor: 'pointer', border: expandedTokenId === token.id ? '1px solid rgba(255,255,255,0.3)' : '' }}
                        >
                            <div className="token-card-header" style={{ display: 'flex', width: '100%', alignItems: 'center' }}>

                                {/* Token Number & Meta */}
                                <div style={{ display: 'flex', alignItems: 'center', gap: '3rem' }}>
                                    <div className="token-number">
                                        <span style={{ fontSize: '0.75rem', opacity: 0.6, textTransform: 'uppercase', letterSpacing: '1px', display: 'block', marginBottom: '4px' }}>Token</span>
                                        <h3 style={{ fontSize: '2rem', margin: 0, lineHeight: 1 }}>{token.token_number}</h3>
                                    </div>

                                    {/* Info Grid - Horizontal */}
                                    <div className="token-info-grid" style={{ display: 'flex', gap: '2.5rem', fontSize: '0.9rem', color: 'rgba(255,255,255,0.8)' }}>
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
                                <div className="token-details" style={{ marginTop: '1.5rem', paddingTop: '1.5rem', borderTop: '1px solid rgba(255,255,255,0.1)', animation: 'fade-in 0.3s' }}>
                                    <h4 style={{ fontSize: '1rem', marginBottom: '1rem', color: '#94a3b8', textTransform: 'uppercase', letterSpacing: '1px' }}>Order Details</h4>

                                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fill, minmax(200px, 1fr))', gap: '1.5rem' }}>
                                        {(token.order?.order_items || token.order?.items || [])
                                            .filter((item: any) => (item.menu_item?.category || item.menu_item_category) === category)
                                            .map((item: any) => (
                                                <div key={item.id} style={{
                                                    background: 'rgba(255,255,255,0.05)',
                                                    padding: '1rem',
                                                    borderRadius: '8px',
                                                    border: '1px solid rgba(255,255,255,0.1)',
                                                    opacity: item.is_served ? 0.5 : 1,
                                                    display: 'flex',
                                                    flexDirection: 'column',
                                                    gap: '0.5rem'
                                                }}>
                                                    <span style={{ fontSize: '1.2rem', fontWeight: 'bold' }}>{item.quantity}x</span>
                                                    <span style={{ fontSize: '1rem', opacity: 0.9 }}>{item.menu_item.name}</span>
                                                    {item.is_served && <span style={{ fontSize: '0.8rem', color: '#22c55e' }}>Served</span>}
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
                                                background: 'rgba(255,255,255,0.1)',
                                                borderRadius: '6px',
                                                border: 'none',
                                                color: 'white',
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
                    border: 1px solid rgba(255, 255, 255, 0.1); 
                    background: rgba(255, 255, 255, 0.03);
                }
                .token-card-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    padding-bottom: 0.5rem;
                    border-bottom: 1px solid rgba(255,255,255,0.1);
                }
                .token-number h3 {
                    margin: 0;
                    background: linear-gradient(45deg, #fff, #ddd);
                    -webkit-background-clip: text;
                    -webkit-text-fill-color: transparent;
                }
                .info-label {
                    display: block;
                    font-size: 0.7rem;
                    opacity: 0.5;
                    margin-bottom: 2px;
                }
                .info-value {
                    color: white;
                    font-weight: 500;
                }
                .btn-serve {
                    background: #22c55e;
                    color: white;
                    border: none;
                    padding: 0.5rem 1.2rem;
                    border-radius: 8px;
                    font-weight: bold;
                    cursor: pointer;
                    transition: transform 0.1s;
                    box-shadow: 0 4px 12px rgba(34, 197, 94, 0.3);
                }
                .btn-serve:hover {
                    transform: scale(1.05);
                    background: #16a34a;
                }
                .live-badge {
                    background: rgba(255,255,255,0.1);
                    padding: 4px 12px;
                    border-radius: 20px;
                    font-size: 0.85rem;
                    border: 1px solid rgba(255,255,255,0.2);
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
