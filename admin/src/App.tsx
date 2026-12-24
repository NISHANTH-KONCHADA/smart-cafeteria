/**
 * @fileoverview Root Application Component for the Smart Cafeteria Admin Dashboard.
 *
 * Manages authentication state, role-based routing, and renders the
 * sidebar navigation alongside the active view (queue, menu, slots, etc.).
 * Supports two roles: ADMIN (full access) and STAFF (limited to queue operations).
 *
 * @module App
 */

import { useState } from 'react'
import * as api from './api'
import Sidebar from './components/Sidebar'
import MenuManager from './components/MenuManager'
import SlotManager from './components/SlotManager'
import QRScanner from './components/QRScanner'
import Login from './components/Login'
import WalkInOrder from './components/WalkInOrder'
import PendingQueue from './components/PendingQueue'
import StationQueue from './components/StationQueue'
import ServedHistory from './components/ServedHistory'
import KitchenView from './components/KitchenView'
import AnalyticsDashboard from './components/AnalyticsDashboard'
import './index.css'

/**
 * Main application component with authentication and role-based routing.
 *
 * Renders the Login page when unauthenticated. Once logged in, displays
 * a sidebar with navigation tabs and the corresponding content panel.
 *
 * @returns {JSX.Element} The rendered application.
 */
function App() {
  const [isAuthenticated, setIsAuthenticated] = useState(!!localStorage.getItem('admin_token'))
  const [role, setRole] = useState(localStorage.getItem('admin_role'))
  const [activeTab, setActiveTab] = useState('pending') // Changed default

  // ... (Keep generic auth effects) ...
  // But strictly speaking, the generic "status" fetch in App.tsx was for the sidebar count.
  // Sidebar handles its own polling now, so we can remove status logic from App.tsx or keep it minimal.
  // Sidebar component uses api.getQueueStatus() internally now (updated in Step 1067).
  // So we can clean up App.tsx state significantly.

  const handleLoginSuccess = (userRole: string) => {
    setIsAuthenticated(true)
    setRole(userRole)
    setActiveTab('pending')
  }

  const handleLogout = () => {
    api.logout()
    setIsAuthenticated(false)
    setRole(null)
  }

  if (!isAuthenticated) {
    return <Login onLoginSuccess={handleLoginSuccess} />
  }

  const renderContent = () => {
    switch (activeTab) {
      case 'menu': return role?.toUpperCase() === 'ADMIN' ? <MenuManager /> : null
      case 'slots': return role?.toUpperCase() === 'ADMIN' ? <SlotManager /> : null
      case 'walkin': return <WalkInOrder />
      case 'analytics': return role?.toUpperCase() === 'ADMIN' ? <AnalyticsDashboard /> : null

      // New Routes
      case 'pending': return <PendingQueue />
      case 'prep': return <KitchenView />
      case 'snacks': return <StationQueue category="SNACKS" title="Snacks Station" />
      case 'main': return <StationQueue category="MAIN_COURSE" title="Main Course Station" />
      case 'bev': return <StationQueue category="BEVERAGES" title="Beverages Station" />
      case 'served': return <ServedHistory />

      case 'scanner':
        return (
          <div className="scanner-page">
            <h1 className="page-title">Check-in Scanner</h1>
            <QRScanner
              onScan={async (tokenData) => {
                // Modified: Send raw token string (e.g., "W-320", "TKN-XYZ") directly
                try {
                  if (!tokenData) return;

                  await api.markArrivedByNumber(tokenData);
                  // Using browser alert for simplicity, but toaster in QRScanner handles success state too if we passed callback correctly
                  // Since QRScanner handles its own UI state based on promise resolution, 
                  // we just need to ensure we throw if error, resolve if success.
                  // The component already shows "Arrival Confirmed" on success.
                } catch (e: any) {
                  const items = e.response?.data?.detail;
                  throw new Error(items || "Failed to mark arrived");
                }
              }}
            />
          </div>
        )
      default: return <PendingQueue />
    }
  }

  return (
    <div className="dashboard-container">
      <Sidebar
        activeTab={activeTab}
        setActiveTab={setActiveTab}
        onLogout={handleLogout}
      />

      <main className="main-content">
        {renderContent()}
      </main>
    </div>
  )
}

export default App
