/**
 * @fileoverview Admin Login Component.
 *
 * Renders the authentication form for admin/staff users.
 * Maps the username input to email for backend compatibility and stores
 * the JWT token, role, and username in localStorage on success.
 *
 * @module Login
 */
import React, { useState } from 'react';
import * as api from '../api';

interface LoginProps {
    onLoginSuccess: (role: string) => void;
}

const Login: React.FC<LoginProps> = ({ onLoginSuccess }) => {
    const [username, setUsername] = useState('');
    const [password, setPassword] = useState('');
    const [error, setError] = useState('');
    const [loading, setLoading] = useState(false);

    const handleSubmit = async (e: React.FormEvent) => {
        e.preventDefault();
        // Reset local state and initiate secure session handshake
        setLoading(true);
        setError('');
        try {
            // Map username to email for backend compatibility
            const data = await api.adminLogin({ email: username, password });
            onLoginSuccess(data.role);
        } catch (err: any) {
            setError(err.response?.data?.detail || 'Login failed');
        } finally {
            setLoading(false);
        }
    };

    return (
        <div className="login-container">
            <div className="glass-card login-card">
                <div className="login-header">
                    <img src="/logo.png" alt="Logo" className="login-logo" style={{ width: 60, height: 60, marginBottom: 15 }} />
                    <h2>Canteen Management</h2>
                    <p>Enter your credentials to access the console</p>
                </div>

                <form onSubmit={handleSubmit} className="login-form">
                    <div className="form-group">
                        <label>Username</label>
                        <input
                            type="text"
                            className="glass-input"
                            placeholder="admin or staff"
                            value={username}
                            onChange={(e) => setUsername(e.target.value)}
                            required
                        />
                    </div>

                    <div className="form-group">
                        <label>Password</label>
                        <input
                            type="password"
                            className="glass-input"
                            placeholder="••••••••"
                            value={password}
                            onChange={(e) => setPassword(e.target.value)}
                            required
                        />
                    </div>

                    {error && <div className="error-message">{error}</div>}

                    <button
                        type="submit"
                        className="login-button"
                        disabled={loading}
                    >
                        {loading ? 'Authenticating...' : 'Sign In'}
                    </button>
                </form>

                <div className="login-footer">
                    <p>© 2026 Smart Canteen System</p>
                </div>
            </div>
        </div>
    );
};

export default Login;
