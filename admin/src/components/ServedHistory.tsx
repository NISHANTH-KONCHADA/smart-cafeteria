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
        api.getServedTokens().then(setHistory).catch(console.error);
    }, []);

    return (
        <div className="history-container animate-fade-in">
            <div className="queue-header">
                <h2>Served History</h2>
                <p>Recently completed orders</p>
            </div>

            <div className="history-list">
                {history.map(token => (
                    <div
                        key={token.id}
                        className="glass-card history-item"
                        style={{ marginBottom: '1rem', opacity: 0.8, cursor: 'pointer' }}
                        onClick={() => setSelectedToken(token)}
                    >
                        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                            <div>
                                <h4 style={{ margin: 0, textDecoration: 'line-through', color: '#aaa' }}>Token {token.token_number}</h4>
                                <span style={{ fontSize: '0.8rem', color: '#888' }}>
                                    Served at {new Date(token.served_time).toLocaleTimeString()}
                                </span>
                            </div>
                            <div style={{ textAlign: 'right', display: 'flex', alignItems: 'center', gap: '15px' }}>
                                <Eye size={16} color="#aaa" />
                                <span className="status-pill available">SERVED</span>
                            </div>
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
