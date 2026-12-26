/**
 * @fileoverview Slot Manager Component (Admin Only).
 *
 * Manages cafeteria pickup time slots per date. Admins can create, edit,
 * and delete slots with configurable start/end times and student capacity.
 * Uses date-based filtering with auto-refresh on date change.
 *
 * @module SlotManager
 */
import React, { useState, useEffect, useCallback } from 'react';
import { Plus, Trash2, Calendar as CalendarIcon, Clock, Users as UsersIcon } from 'lucide-react';
import * as api from '../api';

const SlotManager: React.FC = () => {
    const [slots, setSlots] = useState<any[]>([]);
    const [loading, setLoading] = useState(true);
    const [targetDate, setTargetDate] = useState(new Date().toISOString().split('T')[0]);
    const [newSlot, setNewSlot] = useState({
        start_time: '12:00',
        end_time: '12:30',
        capacity: 50,
        date: targetDate
    });

    const [editingSlot, setEditingSlot] = useState<any | null>(null);

    const fetchSlots = useCallback(async () => {
        try {
            setLoading(true);
            const data = await api.getSlots(targetDate);
            setSlots(data);
        } catch (err) {
            console.error(err);
        } finally {
            setLoading(false);
        }
    }, [targetDate]);

    useEffect(() => {
        fetchSlots();
    }, [fetchSlots]);

    const handleCreate = async () => {
        try {
            await api.createSlot({
                ...newSlot,
                date: targetDate
            });
            fetchSlots();
        } catch (err) {
            alert("Failed to create slot. Check time format (HH:MM).");
        }
    };

    const handleUpdate = async () => {
        if (!editingSlot) return;
        try {
            await api.updateSlot(editingSlot.id, {
                ...editingSlot,
                date: targetDate // Preserve date
            });
            setEditingSlot(null);
            fetchSlots();
        } catch (err) {
            alert("Failed to update slot");
        }
    };

    const handleDelete = async (id: number) => {
        if (!confirm("Are you sure?")) return;
        try {
            await api.deleteSlot(id);
            fetchSlots();
        } catch (err) {
            alert("Failed to delete slot");
        }
    };

    return (
        <div className="manager-container animate-fade-in">
            <div className="manager-header">
                <h2>Slot Management</h2>
                <p>Define pickup windows and student capacity limits</p>
            </div>

            <div className="date-picker-bar glass-card">
                <CalendarIcon size={18} />
                <input
                    type="date"
                    value={targetDate}
                    onChange={(e) => setTargetDate(e.target.value)}
                />
                <span className="info-text">Managing slots for this date</span>
            </div>

            <div className="glass-card add-form" style={{ marginBottom: '2rem' }}>
                <h3>Add New Slot</h3>
                <div className="form-grid slots">
                    <div className="input-group">
                        <label>Start Time</label>
                        <input
                            type="time"
                            value={newSlot.start_time}
                            onChange={(e) => setNewSlot({ ...newSlot, start_time: e.target.value })}
                        />
                    </div>
                    <div className="input-group">
                        <label>End Time</label>
                        <input
                            type="time"
                            value={newSlot.end_time}
                            onChange={(e) => setNewSlot({ ...newSlot, end_time: e.target.value })}
                        />
                    </div>
                    <div className="input-group">
                        <label>Capacity</label>
                        <input
                            type="number"
                            value={newSlot.capacity}
                            onChange={(e) => setNewSlot({ ...newSlot, capacity: parseInt(e.target.value) })}
                        />
                    </div>
                    <button className="btn btn-primary" onClick={handleCreate} style={{ marginTop: 'auto', height: '42px' }}>
                        <Plus size={18} /> CREATE SLOT
                    </button>
                </div>
            </div>

            <div className="slots-list">
                {loading ? (
                    <p>Loading slots...</p>
                ) : slots.length === 0 ? (
                    <div className="empty-state">
                        <p>No slots scheduled for this date.</p>
                    </div>
                ) : (
                    slots.map((slot) => (
                        <div key={slot.id} className="glass-card slot-item">
                            {editingSlot?.id === slot.id ? (
                                <div className="edit-mode-slot" style={{ display: 'flex', gap: '1rem', alignItems: 'center', width: '100%' }}>
                                    <div className="input-group">
                                        <input
                                            type="time"
                                            value={editingSlot.start_time?.substring(0, 5)}
                                            onChange={(e) => setEditingSlot({ ...editingSlot, start_time: e.target.value })}
                                        />
                                    </div>
                                    <span>to</span>
                                    <div className="input-group">
                                        <input
                                            type="time"
                                            value={editingSlot.end_time?.substring(0, 5)}
                                            onChange={(e) => setEditingSlot({ ...editingSlot, end_time: e.target.value })}
                                        />
                                    </div>
                                    <div className="input-group" style={{ width: '80px' }}>
                                        <input
                                            type="number"
                                            value={editingSlot.capacity}
                                            onChange={(e) => setEditingSlot({ ...editingSlot, capacity: parseInt(e.target.value) })}
                                        />
                                    </div>
                                    <div className="actions" style={{ marginLeft: 'auto', display: 'flex', gap: '0.5rem' }}>
                                        <button onClick={handleUpdate} className="btn-icon success"><Plus size={18} /></button>
                                        <button onClick={() => setEditingSlot(null)} className="btn-icon danger"><Trash2 size={18} /></button>
                                    </div>
                                </div>
                            ) : (
                                <>
                                    <div className="slot-time" onClick={() => setEditingSlot(slot)} style={{ cursor: 'pointer' }}>
                                        <Clock size={16} />
                                        <span>{slot.start_time.substring(0, 5)} - {slot.end_time.substring(0, 5)}</span>
                                    </div>
                                    <div className="slot-capacity" onClick={() => setEditingSlot(slot)} style={{ cursor: 'pointer' }}>
                                        <UsersIcon size={16} />
                                        <span>Total Capacity: <strong>{slot.capacity}</strong></span>
                                    </div>
                                    <button className="btn-icon danger" onClick={() => handleDelete(slot.id)}><Trash2 size={16} /></button>
                                </>
                            )}
                        </div>
                    ))
                )}
            </div>
        </div>
    );
};

export default SlotManager;
