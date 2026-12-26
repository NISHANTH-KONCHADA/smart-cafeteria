/**
 * @fileoverview Served History Component.
 *
 * Displays a chronological log of all fully served tokens.
 * Each token card shows order details and completion timestamp.
 * Polls the backend every 10 seconds for new completions.
 *
 * @module ServedHistory
 */
import React, { useState, useEffect } from 'react';
import { Eye } from 'lucide-react';
import * as api from '../api';
import TokenDetailModal from './TokenDetailModal';

const ServedHistory: React.FC = () => {
    const [history, setHistory] = useState<any[]>([]);
    const [selectedToken, setSelectedToken] = useState<any | null>(null);

    useEffect(() => {
        const load = () => api.getServedTokens().then(setHistory).catch(console.error);
        load();
        const interval = setInterval(load, 10000);
        return () => clearInterval(interval);
    }, []);

    return (
        <div className="history-container animate-fade-in">
            <div className="queue-header">
                <h2>Served History</h2>
                <p>Recently completed orders</p>
            </div>

            <div className="history-list minimal-list">
                {history.map(token => (
                    <div
                        key={token.id}
                        className="minimal-list-row history-item"
                        style={{ cursor: 'pointer' }}
                        onClick={() => setSelectedToken(token)}
                    >
                        <div>
                            <h4 style={{ margin: 0, fontSize: '0.92rem', fontWeight: 500, color: 'var(--text)' }}>
                                {token.token_number}
                            </h4>
                            <span style={{ fontSize: '0.78rem', color: 'var(--text-muted)' }}>
                                Served at {new Date(token.served_time).toLocaleTimeString()}
                            </span>
                        </div>
                        <div style={{ textAlign: 'right', display: 'flex', alignItems: 'center', gap: '12px' }}>
                            <span className="status-pill available">Served</span>
                            <Eye size={15} strokeWidth={1.65} color="var(--text-faint)" />
                        </div>
                    </div>
                ))}
            </div>

            {selectedToken && (
                <TokenDetailModal
                    token={selectedToken}
                    onClose={() => setSelectedToken(null)}
                />
            )}
        </div>
    );
};

export default ServedHistory;
