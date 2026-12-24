/**
 * @fileoverview QR Code Scanner Component.
 *
 * Uses the device camera to scan student QR tokens for arrival confirmation.
 * Provides visual feedback via animated success/error states. Scanned token
 * strings are passed to the parent via the {@link QRScannerProps.onScan} callback.
 *
 * @module QRScanner
 */
import React, { useState } from 'react';
import { Scanner } from '@yudiel/react-qr-scanner';
import { motion, AnimatePresence } from 'framer-motion';
import { CheckCircle, XCircle, Camera, Loader2 } from 'lucide-react';

interface QRScannerProps {
    onScan: (tokenData: string) => Promise<void>;
}

const QRScanner: React.FC<QRScannerProps> = ({ onScan }) => {
    const [lastScanned, setLastScanned] = useState<string | null>(null);
    const [status, setStatus] = useState<'idle' | 'processing' | 'success' | 'error'>('idle');
    const [message, setMessage] = useState<string>('Ready to scan');

    const handleScan = async (detectedCodes: any[]) => {
        if (detectedCodes.length === 0 || status === 'processing' || status === 'success') return;

        const rawValue = detectedCodes[0].rawValue;
        if (rawValue === lastScanned) return;

        console.log("Scanned:", rawValue);
        setLastScanned(rawValue);
        setStatus('processing');
        setMessage('Verifying token...');

        try {
            // Assume the QR contains the "Token Number" (e.g. "T-101") or just the token string.
            // Ideally backend expects ID, but if we scan the string, we might need an endpoint to lookup by string.
            // For now, let's assume the QR contains the numeric ID or we iterate to find it.
            // WAIT - In `pendingTokens` we have `id` and `token_number`.
            // The QR usually encodes `token_number` (String).
            // We need a way to map Token Number -> ID. 
            // Since we don't have a direct "Arrive by Token Number" API, we might need one or fetch list.
            // Let's assume onScan prop handles the logic of finding ID from Number.

            // Actually, let's pass the raw string and let parent handle it.
            // But the prop is defined as `tokenId: number`. 
            // Let's change the interface in the component slightly or handle parsing if it's JSON.
            // In token_screen.dart: QrImageView(data: token) -> token is "T-1001" string.

            // So we need to look up the ID from the list of pending tokens in the parent.
            // For now, I'll pass the raw string to a modified prop or parse it if it looks like an ID.
            // Let's pretend the QR contains the ID for a moment? NO, the dart code says `data: token` (string).

            // I will update the prop to accept string string, OR handled by parent.
            // Let's verify `onScan` in parent.

            // I'll emit the raw value for now, let parent find the ID.
            // Wait, I can't change prop type if I defined it as number above.
            // Let's use `any` for now or better, update the plan.
            // I will change prop to `onScan: (tokenData: string) => Promise<void>`

            await onScan(rawValue);

            setStatus('success');
            setMessage(`Arrival Confirmed: ${rawValue}`);

            // Reset after delay
            setTimeout(() => {
                setStatus('idle');
                setLastScanned(null);
                setMessage('Ready to scan next');
            }, 3000);

        } catch (err: any) {
            setStatus('error');
            setMessage(err.message || 'Invalid Token or Failed to mark');
            setTimeout(() => {
                setStatus('idle');
                setLastScanned(null);
                setMessage('Ready to scan');
            }, 3000);
        }
    };

    return (
        <div className="scanner-container glass-card">
            <div className="scanner-header">
                <h2><Camera className="icon" /> Token Scanner</h2>
                <div className={`status-badge ${status}`}>
                    {status === 'processing' && <Loader2 className="spin" size={14} />}
                    {status === 'success' && <CheckCircle size={14} />}
                    {status === 'error' && <XCircle size={14} />}
                    <span>{message}</span>
                </div>
            </div>

            <div className="scanner-viewport">
                <Scanner
                    onScan={handleScan}
                    components={{
                        torch: true,   // Allow flashlight
                    }}
                    styles={{
                        container: { borderRadius: '16px', overflow: 'hidden' },
                        video: { objectFit: 'cover' }
                    }}
                />

                <div className="scanner-overlay">
                    <div className="scan-frame" />
                </div>

                <AnimatePresence>
                    {status === 'success' && (
                        <motion.div
                            initial={{ scale: 0, opacity: 0 }}
                            animate={{ scale: 1, opacity: 1 }}
                            exit={{ scale: 0, opacity: 0 }}
                            className="success-pop"
                        >
                            <CheckCircle size={64} color="#4ade80" />
                        </motion.div>
                    )}
                </AnimatePresence>
            </div>

            <p className="helper-text">Point camera at the student's QR code</p>
        </div>
    );
};

export default QRScanner;
