/**
 * @fileoverview Walk-In Point of Sale (POS) Component.
 *
 * Provides a POS interface for walk-in customers who order in person
 * without using the mobile app. Features a split-panel layout with
 * a searchable menu on the left and a cart/billing panel on the right.
 * Automatically filters menu items by the current meal period.
 *
 * @module WalkInOrder
 */
import { useState, useEffect } from 'react';
import * as api from '../api';
import { ShoppingCart, Plus, Minus, Trash2, Printer, FileText, Search, CheckCircle, Receipt } from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';

const CATEGORIES = ['MAIN_COURSE', 'SNACKS', 'BEVERAGES'];
const CATEGORY_LABELS: Record<string, string> = {
    MAIN_COURSE: '🍗 Main Course',
    SNACKS: '🍪 Snacks',
    BEVERAGES: '🥤 Beverages',
};

const WalkInOrder = () => {
    const [menu, setMenu] = useState<any[]>([]);
    const [cart, setCart] = useState<{ item: any, quantity: number }[]>([]);
    const [loading, setLoading] = useState(true);
    const [search, setSearch] = useState('');
    const [activeCategory, setActiveCategory] = useState<string>('ALL');
    const [successOrder, setSuccessOrder] = useState<any>(null);

    useEffect(() => {
        loadMenu();
    }, []);

    const loadMenu = async () => {
        try {
            const data = await api.getMenuForWalkIn();
            setMenu(data);
        } catch (e) {
            console.error(e);
        } finally {
            setLoading(false);
        }
    };

    const getMealPeriodLabel = () => {
        const h = new Date().getHours();
        const m = new Date().getMinutes();
        const total = h * 60 + m;
        if (total >= 450 && total <= 600) return '🌅 Breakfast Menu';
        if (total >= 720 && total <= 900) return '☀️ Lunch Menu';
        if (total >= 1080 && total <= 1200) return '🌙 Dinner Menu';
        return '⏰ All-Day Items';
    };

    const filteredMenu = menu.filter(item => {
        const matchesSearch = item.name.toLowerCase().includes(search.toLowerCase());
        const matchesCategory = activeCategory === 'ALL' || (item.category || 'SNACKS') === activeCategory;
        return matchesSearch && matchesCategory;
    });

    const addToCart = (item: any) => {
        setCart(prev => {
            const existing = prev.find(p => p.item.id === item.id);
            if (existing) {
                return prev.map(p => p.item.id === item.id ? { ...p, quantity: p.quantity + 1 } : p);
            }
            return [...prev, { item, quantity: 1 }];
        });
    };

    const removeFromCart = (itemId: number) => {
        setCart(prev => prev.filter(p => p.item.id !== itemId));
    };

    const updateQuantity = (itemId: number, delta: number) => {
        setCart(prev => prev.map(p => {
            if (p.item.id === itemId) {
                const newQty = Math.max(1, p.quantity + delta);
                return { ...p, quantity: newQty };
            }
            return p;
        }));
    };

    const calculateTotal = () => {
        return cart.reduce((sum, p) => sum + (p.item.price * p.quantity), 0);
    };

    const handlePlaceOrder = async () => {
        if (cart.length === 0) return;
        setLoading(true);

        let order = null;
        try {
            const items = cart.map(p => ({
                menu_item_id: p.item.id,
                quantity: p.quantity
            }));
            order = await api.createWalkInOrder(items);
            setCart([]);
            setSuccessOrder(order);
        } catch (e: any) {
            console.error("Order Failure:", e);
            if (!order) {
                alert("Failed to place order. " + (e.response?.data?.detail || "Please try again."));
            }
        } finally {
            setLoading(false);
        }
    };

    const getCartItemCount = (itemId: number) => {
        const found = cart.find(p => p.item.id === itemId);
        return found ? found.quantity : 0;
    };

    return (
        <div className="walkin-pos-container">
            {/* LEFT PANEL: MENU */}
            <div className="walkin-menu-panel">
                {/* Header with search */}
                <div className="walkin-menu-header">
                    <div>
                        <h2>Walk-in Menu</h2>
                        <span style={{ fontSize: '0.78rem', color: 'var(--text-muted)', fontWeight: 500 }}>{getMealPeriodLabel()}</span>
                    </div>
                    <div className="walkin-search-box">
                        <Search size={16} />
                        <input
                            type="text"
                            placeholder="Search items..."
                            value={search}
                            onChange={(e) => setSearch(e.target.value)}
                        />
                    </div>
                </div>

                {/* Category Tabs */}
                <div className="walkin-category-tabs">
                    <button
                        className={`category-tab ${activeCategory === 'ALL' ? 'active' : ''}`}
                        onClick={() => setActiveCategory('ALL')}
                    >
                        All
                    </button>
                    {CATEGORIES.map(cat => (
                        <button
                            key={cat}
                            className={`category-tab ${activeCategory === cat ? 'active' : ''}`}
                            onClick={() => setActiveCategory(cat)}
                        >
                            {CATEGORY_LABELS[cat]}
                        </button>
                    ))}
                </div>

                {/* Scrollable Item List */}
                <div className="walkin-item-list">
                    {filteredMenu.length === 0 ? (
                        <div className="walkin-empty">
                            <p>No items found</p>
                        </div>
                    ) : (
                        filteredMenu.map(item => {
                            const isOOS = item.quantity <= 0;
                            const inCart = getCartItemCount(item.id);
                            return (
                                <div
                                    key={item.id}
                                    className={`walkin-item-row ${isOOS ? 'oos' : ''} ${inCart > 0 ? 'in-cart' : ''}`}
                                    onClick={() => !isOOS && addToCart(item)}
                                >
                                    <div className="walkin-item-name">
                                        <span className="item-name-text">{item.name}</span>
                                        {isOOS && <span className="oos-tag">Out of Stock</span>}
                                        {inCart > 0 && <span className="cart-qty-tag">×{inCart} in cart</span>}
                                    </div>
                                    <div className="walkin-item-right">
                                        <span className="walkin-item-price">₹{parseFloat(item.price).toFixed(0)}</span>
                                        {!isOOS && (
                                            <button
                                                className="walkin-add-btn"
                                                onClick={(e) => { e.stopPropagation(); addToCart(item); }}
                                            >
                                                <Plus size={16} />
                                            </button>
                                        )}
                                    </div>
                                </div>
                            );
                        })
                    )}
                </div>
            </div>

            {/* RIGHT PANEL: CART / BILL */}
            <div className="walkin-cart-panel">
                <div className="walkin-cart-header">
                    <div className="cart-title-row">
                        <ShoppingCart size={20} />
                        <h2>Current Bill</h2>
                    </div>
                    <span className="cart-item-count">{cart.reduce((a, b) => a + b.quantity, 0)} Items</span>
                </div>

                <div className="walkin-cart-items">
                    {cart.length === 0 ? (
                        <div className="walkin-empty">
                            <FileText size={40} opacity={0.3} />
                            <p>No items added</p>
                        </div>
                    ) : (
                        <AnimatePresence>
                            {cart.map(({ item, quantity }) => (
                                <motion.div
                                    key={item.id}
                                    className="walkin-cart-row"
                                    initial={{ opacity: 0, x: 20 }}
                                    animate={{ opacity: 1, x: 0 }}
                                    exit={{ opacity: 0, x: -20 }}
                                >
                                    <div className="cart-row-left">
                                        <h4>{item.name}</h4>
                                        <span className="cart-unit-price">₹{item.price} × {quantity}</span>
                                    </div>
                                    <div className="cart-row-right">
                                        <span className="cart-row-total">₹{(item.price * quantity).toFixed(0)}</span>
                                        <div className="cart-qty-controls">
                                            <button onClick={() => updateQuantity(item.id, -1)}><Minus size={12} /></button>
                                            <span className="cart-qty-value">{quantity}</span>
                                            <button onClick={() => updateQuantity(item.id, 1)}><Plus size={12} /></button>
                                        </div>
                                        <button className="cart-delete-btn" onClick={() => removeFromCart(item.id)}>
                                            <Trash2 size={14} />
                                        </button>
                                    </div>
                                </motion.div>
                            ))}
                        </AnimatePresence>
                    )}
                </div>

                <div className="walkin-bill-footer">
                    <div className="walkin-total-row">
                        <span>Total Amount</span>
                        <span>₹{calculateTotal().toFixed(2)}</span>
                    </div>

                    <button
                        className="walkin-order-btn"
                        disabled={cart.length === 0 || loading}
                        onClick={handlePlaceOrder}
                    >
                        {loading ? (
                            <span className="loader-mini"></span>
                        ) : (
                            <>
                                <Printer size={18} />
                                Generate Bill & Order
                            </>
                        )}
                    </button>
                </div>
            </div>

            {/* ORDER SUCCESS MODAL */}
            <AnimatePresence>
                {successOrder && (
                    <motion.div
                        className="walkin-success-overlay"
                        initial={{ opacity: 0 }}
                        animate={{ opacity: 1 }}
                        exit={{ opacity: 0 }}
                        onClick={() => setSuccessOrder(null)}
                    >
                        <motion.div
                            className="walkin-success-card"
                            initial={{ scale: 0.9, y: 20 }}
                            animate={{ scale: 1, y: 0 }}
                            exit={{ scale: 0.9, y: 20 }}
                            onClick={(e) => e.stopPropagation()}
                        >
                            <div className="walkin-success-icon">
                                <CheckCircle size={34} />
                            </div>
                            <h2>Order Confirmed</h2>
                            <p className="sub">
                                Order #{successOrder.id} · Paid at counter · Added to kitchen queue
                            </p>

                            {successOrder.token_number && (
                                <div className="walkin-token-display">
                                    <div className="label">Queue Token</div>
                                    <div className="token">{successOrder.token_number}</div>
                                </div>
                            )}

                            <div className="walkin-bill-mini">
                                {(successOrder.order_items || []).map((oi: any) => (
                                    <div key={oi.id} className="bill-row">
                                        <span className="muted">{oi.quantity}× {oi.menu_item?.name || oi.menu_item_name || 'Item'}</span>
                                        <span>₹{(Number(oi.price_at_order) * oi.quantity).toFixed(0)}</span>
                                    </div>
                                ))}
                                <div className="bill-row total">
                                    <span>Total</span>
                                    <span>₹{Number(successOrder.total_amount).toFixed(0)}</span>
                                </div>
                            </div>

                            <div className="walkin-success-actions">
                                <button className="btn btn-secondary" onClick={() => window.print()}>
                                    <Receipt size={16} /> Print Bill
                                </button>
                                <button className="btn btn-primary" onClick={() => setSuccessOrder(null)}>
                                    New Order
                                </button>
                            </div>
                        </motion.div>
                    </motion.div>
                )}
            </AnimatePresence>

            {/* PRINT-ONLY RECEIPT */}
            {successOrder && (
                <div className="print-area">
                    <div className="receipt">
                        <h2>Smart Cafeteria</h2>
                        <p className="center">Walk-in Order #{successOrder.id}</p>
                        <p className="center">{new Date().toLocaleString()}</p>
                        {successOrder.token_number && (
                            <p className="center" style={{ fontWeight: 800, fontSize: '18px', margin: '8px 0' }}>
                                TOKEN: {successOrder.token_number}
                            </p>
                        )}
                        <hr />
                        {(successOrder.order_items || []).map((oi: any) => (
                            <div key={oi.id} className="row">
                                <span>{oi.quantity}× {oi.menu_item?.name || oi.menu_item_name || 'Item'}</span>
                                <span>₹{(Number(oi.price_at_order) * oi.quantity).toFixed(0)}</span>
                            </div>
                        ))}
                        <hr />
                        <div className="row total">
                            <span>TOTAL</span>
                            <span>₹{Number(successOrder.total_amount).toFixed(0)}</span>
                        </div>
                        <p className="center" style={{ marginTop: '12px' }}>Payment: Cash · Thank you!</p>
                    </div>
                </div>
            )}
        </div>
    );
};

export default WalkInOrder;
