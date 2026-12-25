/**
 * @fileoverview Menu Manager Component (Admin Only).
 *
 * Full CRUD interface for managing cafeteria menu items. Supports creating,
 * editing, and deleting items with category (SNACKS, MAIN_COURSE, BEVERAGES)
 * and meal type (BREAKFAST, LUNCH, DINNER, ALL_DAY) classification.
 * Items are displayed in a categorized accordion layout.
 *
 * @module MenuManager
 */
import React, { useState, useEffect } from 'react';
import { Plus, Edit2, Trash2, Check, X, AlertCircle, Monitor, ExternalLink } from 'lucide-react';
import * as api from '../api';

const CATEGORIES = ["SNACKS", "MAIN_COURSE", "BEVERAGES"];
const MEAL_TYPES = ["BREAKFAST", "LUNCH", "DINNER", "ALL_DAY"];

const CATEGORY_LABELS: Record<string, string> = {
    SNACKS: '🍪 Snacks',
    MAIN_COURSE: '🍗 Main Course',
    BEVERAGES: '🥤 Beverages',
};

const MEAL_LABELS: Record<string, string> = {
    BREAKFAST: '🌅 Breakfast',
    LUNCH: '☀️ Lunch',
    DINNER: '🌙 Dinner',
    ALL_DAY: '⏰ All Day',
};

const MEAL_COLORS: Record<string, string> = {
    BREAKFAST: '#f59e0b',
    LUNCH: '#10b981',
    DINNER: '#6366f1',
    ALL_DAY: '#64748b',
};

const defaultItem = {
    name: '',
    price: '',
    description: '',
    category: 'SNACKS',
    meal_types: ['ALL_DAY'],
    is_available: true,
    quantity: '0',
};

const selectStyle: React.CSSProperties = {
    padding: '0.75rem',
    borderRadius: '10px',
    border: '1px solid var(--surface-border)',
    background: 'var(--surface-alt)',
    color: 'var(--text)',
    outline: 'none',
};

// Multi-select checkboxes for meal types
const MealTypeSelector = ({
    selected,
    onChange,
    style,
}: {
    selected: string[];
    onChange: (vals: string[]) => void;
    style?: React.CSSProperties;
}) => {

    const handleToggle = (mt: string) => {
        let next: string[];
        if (mt === 'ALL_DAY') {
            next = selected.includes('ALL_DAY') ? (selected.length > 1 ? selected.filter(x => x !== 'ALL_DAY') : ['ALL_DAY']) : ['ALL_DAY'];
        } else {
            const withoutAllDay = selected.filter(x => x !== 'ALL_DAY');
            next = withoutAllDay.includes(mt)
                ? withoutAllDay.filter(x => x !== mt)
                : [...withoutAllDay, mt];
            if (next.length === 0) next = ['ALL_DAY'];
        }
        onChange(next);
    };

    return (
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '6px', ...style }}>
            {MEAL_TYPES.map(mt => {
                const isActive = selected.includes(mt);
                return (
                    <button
                        key={mt}
                        type="button"
                        onClick={() => handleToggle(mt)}
                        style={{
                            padding: '4px 12px',
                            borderRadius: '99px',
                            border: `1.5px solid ${isActive ? MEAL_COLORS[mt] : 'var(--surface-border-strong)'}`,
                            background: isActive ? MEAL_COLORS[mt] + '22' : 'var(--surface-alt)',
                            color: isActive ? MEAL_COLORS[mt] : 'var(--text-muted)',
                            fontSize: '0.75rem',
                            fontWeight: isActive ? 700 : 400,
                            cursor: 'pointer',
                            transition: 'all 0.15s',
                        }}
                    >
                        {MEAL_LABELS[mt]}
                    </button>
                );
            })}
        </div>
    );
};

const MenuManager: React.FC = () => {
    const [items, setItems] = useState<any[]>([]);
    const [loading, setLoading] = useState(true);
    const [editingItem, setEditingItem] = useState<any | null>(null);
    const [newItem, setNewItem] = useState({ ...defaultItem });

    useEffect(() => {
        fetchMenu();
        const interval = setInterval(fetchMenu, 5000);
        return () => clearInterval(interval);
    }, []);

    const fetchMenu = async () => {
        try {
            const data = await api.getMenu();
            setItems(data);
        } catch (err) {
            console.error(err);
        } finally {
            setLoading(false);
        }
    };

    const handleCreate = async () => {
        if (!newItem.name || !newItem.price) return;
        try {
            await api.createMenuItem({
                ...newItem,
                price: parseFloat(newItem.price),
                quantity: parseInt(newItem.quantity) || 0,
            });
            setNewItem({ ...defaultItem });
            fetchMenu();
        } catch (err) {
            alert('Failed to create item');
        }
    };

    const handleUpdate = async () => {
        if (!editingItem) return;
        try {
            await api.updateMenuItem(editingItem.id, {
                ...editingItem,
                price: parseFloat(editingItem.price.toString()),
                quantity: parseInt(editingItem.quantity.toString()) || 0,
            });
            setEditingItem(null);
            fetchMenu();
        } catch (err) {
            alert('Failed to update item');
        }
    };

    const handleDelete = async (id: number) => {
        if (!confirm('Are you sure?')) return;
        try {
            await api.deleteMenuItem(id);
            fetchMenu();
        } catch (err: any) {
            alert(err?.response?.data?.detail || 'Failed to delete item');
        }
    };

    const renderItemCard = (item: any) => {
        const mealTypes: string[] = item.meal_types || ['ALL_DAY'];
        return (
            <div key={item.id} className="glass-card item-card" style={{ marginBottom: '1rem' }}>
                {editingItem?.id === item.id ? (
                    <div className="edit-mode">
                        <input
                            value={editingItem.name}
                            onChange={(e) => setEditingItem({ ...editingItem, name: e.target.value })}
                            placeholder="Name"
                        />
                        <select
                            value={editingItem.category}
                            onChange={(e) => setEditingItem({ ...editingItem, category: e.target.value })}
                            style={{ ...selectStyle, width: '100%', marginBottom: '0.5rem' }}
                        >
                            {CATEGORIES.map(cat => (
                                <option key={cat} value={cat}>{cat.replace('_', ' ')}</option>
                            ))}
                        </select>
                        <p style={{ fontSize: '0.7rem', color: 'var(--text-muted)', marginBottom: '4px' }}>Meal Availability (multi-select):</p>
                        <MealTypeSelector
                            selected={editingItem.meal_types || ['ALL_DAY']}
                            onChange={(v) => setEditingItem({ ...editingItem, meal_types: v })}
                            style={{ marginBottom: '0.5rem' }}
                        />
                        <div className="row">
                            <input
                                type="number"
                                value={editingItem.price}
                                onChange={(e) => setEditingItem({ ...editingItem, price: e.target.value })}
                                placeholder="Price"
                            />
                            <input
                                type="number"
                                value={editingItem.quantity}
                                onChange={(e) => setEditingItem({ ...editingItem, quantity: e.target.value })}
                                placeholder="Qty"
                            />
                        </div>
                        <input
                            value={editingItem.description || ''}
                            onChange={(e) => setEditingItem({ ...editingItem, description: e.target.value })}
                            placeholder="Description"
                            style={{ marginTop: '0.5rem' }}
                        />
                        <div className="edit-actions">
                            <button onClick={handleUpdate} className="btn-icon success"><Check size={18} /></button>
                            <button onClick={() => setEditingItem(null)} className="btn-icon danger"><X size={18} /></button>
                        </div>
                    </div>
                ) : (
                    <div className="view-mode">
                        <div className="item-info">
                            <h4>{item.name}</h4>
                            <div className="meta-row">
                                <p className="price">₹{parseFloat(item.price).toFixed(2)}</p>
                                <span className={`stock-badge ${item.quantity > 0 ? 'in-stock' : 'out-of-stock'}`}>
                                    {item.quantity} Left
                                </span>
                            </div>
                            <p className="desc">{item.description}</p>
                            <div style={{ display: 'flex', gap: '5px', marginTop: '6px', flexWrap: 'wrap', alignItems: 'center' }}>
                                <span className={`status-pill ${item.quantity > 0 ? 'available' : 'unavailable'}`}>
                                    {item.quantity > 0 ? 'Available' : 'Out of Stock'}
                                </span>
                                {mealTypes.map(mt => (
                                    <span key={mt} style={{
                                        fontSize: '0.68rem',
                                        fontWeight: 700,
                                        padding: '2px 9px',
                                        borderRadius: '99px',
                                        background: MEAL_COLORS[mt] + '22',
                                        color: MEAL_COLORS[mt],
                                        border: `1px solid ${MEAL_COLORS[mt]}44`,
                                    }}>
                                        {MEAL_LABELS[mt]}
                                    </span>
                                ))}
                            </div>
                        </div>
                        <div className="item-actions">
                            <button className="btn-icon" onClick={() => setEditingItem({ ...item, meal_types: item.meal_types || ['ALL_DAY'] })}><Edit2 size={16} /></button>
                            <button className="btn-icon danger" onClick={() => handleDelete(item.id)}><Trash2 size={16} /></button>
                        </div>
                    </div>
                )}
            </div>
        );
    };

    return (
        <div className="manager-container animate-fade-in">
            <div className="manager-header" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '1rem' }}>
                <div>
                    <h2>Menu Management</h2>
                    <p>Assign multiple meal types — e.g. Ghee Roast can be BREAKFAST + DINNER</p>
                </div>
                <button
                    type="button"
                    className="btn btn-secondary"
                    onClick={() => window.open('/?view=menu-display', '_blank', 'noopener,noreferrer')}
                    style={{ padding: '0.5rem 0.95rem', fontSize: '0.84rem', borderRadius: '8px' }}
                >
                    <Monitor size={15} strokeWidth={1.75} />
                    <span>Preview Menu</span>
                    <ExternalLink size={13} strokeWidth={1.75} style={{ opacity: 0.6 }} />
                </button>
            </div>

            <div className="glass-card add-form" style={{ marginBottom: '2rem' }}>
                <h3>Add New Item</h3>
                <div className="form-grid">
                    <input
                        type="text"
                        placeholder="Item Name"
                        value={newItem.name}
                        onChange={(e) => setNewItem({ ...newItem, name: e.target.value })}
                    />
                    <select
                        value={newItem.category}
                        onChange={(e) => setNewItem({ ...newItem, category: e.target.value })}
                        style={selectStyle}
                    >
                        {CATEGORIES.map(cat => (
                            <option key={cat} value={cat}>{cat.replace('_', ' ')}</option>
                        ))}
                    </select>
                    <input
                        type="number"
                        placeholder="Price (₹)"
                        value={newItem.price}
                        onChange={(e) => setNewItem({ ...newItem, price: e.target.value })}
                    />
                    <input
                        type="number"
                        placeholder="Qty"
                        value={newItem.quantity}
                        onChange={(e) => setNewItem({ ...newItem, quantity: e.target.value })}
                        style={{ width: '80px' }}
                    />
                    <input
                        type="text"
                        placeholder="Description"
                        value={newItem.description}
                        onChange={(e) => setNewItem({ ...newItem, description: e.target.value })}
                        style={{ flex: 1 }}
                    />
                </div>
                <div style={{ marginTop: '0.75rem' }}>
                    <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginBottom: '6px' }}>
                        Meal Availability (tap to toggle multiple):
                    </p>
                    <MealTypeSelector
                        selected={newItem.meal_types}
                        onChange={(v) => setNewItem({ ...newItem, meal_types: v })}
                    />
                </div>
                <button className="btn btn-primary" onClick={handleCreate} style={{ marginTop: '1rem' }}>
                    <Plus size={18} /> ADD ITEM
                </button>
            </div>

            {loading ? (
                <p>Loading menu...</p>
            ) : items.length === 0 ? (
                <div className="empty-state">
                    <AlertCircle size={48} />
                    <p>No items found. Add your first menu item above!</p>
                </div>
            ) : (
                <div className="menu-columns" style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: '1.5rem' }}>
                    {CATEGORIES.map(category => (
                        <div key={category} className="menu-column">
                            <h3 style={{
                                textTransform: 'capitalize',
                                marginBottom: '1rem',
                                borderBottom: '2px solid var(--surface-border)',
                                paddingBottom: '0.5rem',
                            }}>
                                {CATEGORY_LABELS[category]}
                            </h3>
                            <div className="column-items">
                                {items.filter(item => (item.category || 'SNACKS') === category).map(renderItemCard)}
                                {items.filter(item => (item.category || 'SNACKS') === category).length === 0 && (
                                    <p style={{ opacity: 0.5, fontStyle: 'italic' }}>No items</p>
                                )}
                            </div>
                        </div>
                    ))}
                </div>
            )}
        </div>
    );
};

export default MenuManager;
