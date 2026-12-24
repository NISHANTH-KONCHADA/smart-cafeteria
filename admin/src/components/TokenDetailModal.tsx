/**
 * @fileoverview Token Detail Modal Component.
 *
 * Displays a fullscreen overlay with complete order/token information:
 * token number, status, order type, student ID, payment method, dining date,
 * slot time, itemised bill, and total amount. Used across PendingQueue,
 * StationQueue, and ServedHistory views.
 *
 * @module TokenDetailModal
 */
import React from 'react';
import { X, FileText, CheckCircle } from 'lucide-react';

interface TokenDetailModalProps {
    token: any;
    onClose: () => void;
}

const inr = (n: any) =>
    '₹' + Number(n ?? 0).toLocaleString('en-IN', { maximumFractionDigits: 2 });

const paymentLabel = (paymentId?: string | null) => {
    if (!paymentId) return 'Unpaid';
    if (paymentId.startsWith('CASH')) return 'Cash (Counter)';
    if (paymentId.startsWith('pay_')) return 'Online (Razorpay)';
    return paymentId;
};

const TokenDetailModal: React.FC<TokenDetailModalProps> = ({ token, onClose }) => {
    if (!token) return null;

    const slot = token.order?.slot;
    const slotTime = slot?.start_time && slot?.end_time
        ? `${slot.start_time.slice(0, 5)} – ${slot.end_time.slice(0, 5)}`
        : slot?.start_time?.slice(0, 5) || 'N/A';
    const statusClass = String(token.status || '').toLowerCase();

    return (
        <div className="modal-overlay animate-fade-in" onClick={onClose}>
            <div className="glass-card modal-content" onClick={e => e.stopPropagation()}>
                <div className="modal-header">
                    <h2>Token Details</h2>
                    <button className="close-btn" onClick={onClose}><X size={20} /></button>
                </div>

                <div className="modal-body">
                    <div style={{ textAlign: 'center', marginBottom: '1.5rem' }}>
                        <span style={{ fontSize: '0.9rem', color: 'var(--text-muted)' }}>Token Number</span>
                        <h1 style={{ fontSize: '3rem', margin: '0.5rem 0', fontWeight: 'bold', letterSpacing: '2px' }}>
                            {token.token_number}
                        </h1>
                        <div className={`status-pill ${statusClass}`} style={{ display: 'inline-block', padding: '4px 14px', fontSize: '0.8rem' }}>
                            {token.status}
                        </div>
                    </div>

                    <div className="detail-grid">
                        <div className="detail-item">
                            <span className="label">Order Type</span>
                            <span className="value">{token.order?.order_type || 'ONLINE'}</span>
                        </div>
                        <div className="detail-item">
                            <span className="label">Student ID</span>
                            <span className="value">{token.order?.student_id ? `#${token.order.student_id}` : 'Walk-in'}</span>
                        </div>
                        <div className="detail-item">
                            <span className="label">Payment Mode</span>
                            <span className="value">{paymentLabel(token.order?.payment_id)}</span>
                        </div>
                        <div className="detail-item">
                            <span className="label">Time</span>
                            <span className="value">{new Date(token.created_at).toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' })}</span>
                        </div>
                        <div className="detail-item">
                            <span className="label">Dining Date</span>
                            <span className="value">{token.order?.slot?.date || 'N/A'}</span>
                        </div>
                        <div className="detail-item">
                            <span className="label">Slot Time</span>
                            <span className="value">{slotTime}</span>
                        </div>
                    </div>

                    <div className="bill-divider"></div>

                    <h4 style={{ display: 'flex', alignItems: 'center', gap: '8px', marginBottom: '1rem' }}>
                        <FileText size={18} /> Order Items
                    </h4>

                    <div className="bill-items">
                        {(token.order?.items || token.order?.order_items || []).map((item: any) => (
                            <div key={item.id} className="bill-item">
                                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', width: '100%' }}>
                                    <span style={{ fontWeight: 'bold', color: 'var(--text)' }}>
                                        {item.quantity}× {item.menu_item_name || item.menu_item?.name || 'Unknown Item'}
                                    </span>
                                    <span style={{ fontWeight: 700 }}>{inr(Number(item.price_at_order) * item.quantity)}</span>
                                </div>
                                {item.is_served && (
                                    <span style={{ fontSize: '0.7rem', color: '#22c55e', display: 'flex', alignItems: 'center', gap: '4px' }}>
                                        <CheckCircle size={10} /> Served
                                    </span>
                                )}
                            </div>
                        ))}
                    </div>

                    <div className="bill-divider"></div>

                    <div className="bill-total" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '1.2rem', fontWeight: 'bold' }}>
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.85rem', textTransform: 'uppercase', letterSpacing: '0.5px' }}>Total Paid</span>
                        <span style={{ color: 'var(--primary)' }}>{inr(token.order?.total_amount)}</span>
                    </div>
                </div>
            </div>

            <style>{`
                .modal-overlay {
                    position: fixed;
                    top: 0; left: 0; right: 0; bottom: 0;
                    background: rgba(0,0,0,0.6);
                    backdrop-filter: blur(5px);
                    display: flex;
                    justify-content: center;
                    align-items: center;
                    z-index: 1000;
                }
                .modal-content {
                    width: 90%;
                    max-width: 700px; /* Increased width */
                    /* glass-card class handles background/border */
                }
                .modal-header {
                    display: flex;
                    justify-content: space-between;
                    align-items: center;
                    margin-bottom: 2rem;
                }
                .close-btn {
                    background: none;
                    border: none;
                    color: var(--text);
                    cursor: pointer;
                    opacity: 0.7;
                    transition: opacity 0.2s;
                }
                .close-btn:hover { opacity: 1; }

                .detail-grid {
                    display: grid;
                    grid-template-columns: repeat(3, 1fr);
                    gap: 1.5rem;
                    margin-bottom: 2rem;
                    background: var(--surface-alt);
                    padding: 1.5rem;
                    border-radius: 12px;
                    border: 1px solid var(--surface-border);
                }

                .detail-item {
                    display: flex;
                    flex-direction: column;
                    gap: 6px;
                }

                .label {
                    font-size: 0.8rem;
                    color: var(--text-muted);
                    text-transform: uppercase;
                    letter-spacing: 0.5px;
                }

                .value {
                    font-size: 1.1rem;
                    font-weight: 500;
                    color: var(--text);
                }

                .bill-divider {
                    height: 1px;
                    background: var(--surface-border);
                    margin: 1.5rem 0;
                }
                .bill-items {
                    display: flex;
                    flex-direction: column;
                    gap: 1rem;
                }
                .bill-item {
                    display: flex;
                    flex-direction: column;
                    padding-bottom: 1rem;
                    border-bottom: 1px dashed var(--surface-border-strong);
                }
                .bill-item:last-child {
                    border-bottom: none;
                    padding-bottom: 0;
                }
            `}</style>
        </div>
    );
};

export default TokenDetailModal;
