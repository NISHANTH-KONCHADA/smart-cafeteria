/**
 * @fileoverview Kitchen Prep View Container Component.
 *
 * Fetches all pending tokens and passes them to the {@link KitchenSummary}
 * child component for aggregated preparation quantity display.
 * Polls every 10 seconds for real-time kitchen workflow updates.
 *
 * @module KitchenView
 */
import React, { useState, useEffect } from 'react';
import * as api from '../api';
import KitchenSummary from './KitchenSummary';

const KitchenView: React.FC = () => {
    const [tokens, setTokens] = useState<any[]>([]);
    const [loading, setLoading] = useState(true);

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
        // Optimize polling interval to balance freshness with server load
        const interval = setInterval(fetchPending, 10000); // 10s poll
        return () => clearInterval(interval);
    }, []);

    return (
        <div className="kitchen-view-container animate-fade-in">
            <div className="queue-header">
                <h2>Kitchen Prep View</h2>
                <p>Aggregated preparation list for Today and Tomorrow</p>
            </div>

            {loading ? (
                <p>Loading...</p>
            ) : (
                <KitchenSummary tokens={tokens} />
            )}
        </div>
    );
};

export default KitchenView;
