/**
 * Logic for updating Live Count based on WebSocket events.
 * (Target for Student 4 - Vitest Testing)
 */

export type LiveCountState = {
    total: number;
    history: string[];
};

export const initialLiveCountState: LiveCountState = {
    total: 0,
    history: []
};

// Pure function reducer for predictability
export const liveCountReducer = (
    state: LiveCountState,
    action: { type: 'ARRIVED' | 'SERVED' | 'DINING_COMPLETED' | 'RESET'; payload?: any }
): LiveCountState => {
    switch (action.type) {
        case 'ARRIVED':
            return {
                ...state,
                total: state.total + 1,
                history: [...state.history, `Token Arrived at ${new Date().toISOString()}`]
            };
        case 'SERVED':
            // Requirement Update: SERVED means they got food but are still dining (Live).
            // Count does NOT decrease.
            return {
                ...state,
                history: [...state.history, `Token Served marked`]
            };
        case 'DINING_COMPLETED':
            // User: "Live count should be decreased only when the avg_dining_time ends"
            return {
                ...state,
                total: Math.max(0, state.total - 1),
                history: [...state.history, `Dining Completed`]
            };
        case 'RESET':
            return initialLiveCountState;
        default:
            return state;
    }
};
