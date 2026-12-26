/**
 * @fileoverview Root Application Component for the Smart Cafeteria Admin Dashboard.
 *
 * Manages authentication state, role-based routing, and renders the
 * sidebar navigation alongside the active view (queue, menu, slots, etc.).
 * Supports two roles: ADMIN (full access) and STAFF (limited to queue operations).
 *
 * @module App
 */

import { useState, useEffect } from 'react'
import { LogOut, Menu } from 'lucide-react'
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
import MenuDisplayPreview from './components/MenuDisplayPreview'
import './index.css'

const TAB_LABELS: Record<string, string> = {
  pending: 'Pending Orders',
  prep: 'Kitchen View',
  snacks: 'Snacks Station',
  main: 'Main Station',
  bev: 'Drinks Station',
  served: 'Served History',
  scanner: 'QR Scanner',
  walkin: 'Walk-in POS',
  analytics: 'Analytics',
  menu: 'Menu Manager',
  slots: 'Slot Manager',
}

/**
 * Main application component with authentication and role-based routing.
 *
 * Renders the Login page when unauthenticated. Once logged in, displays
 * a slim top bar, collapsible minimal sidebar rail, and the active panel.
 *
 * @returns {JSX.Element} The rendered application.
 */
function App() {
  const [isAuthenticated, setIsAuthenticated] = useState(() => api.hasValidAdminToken())
  const [role, setRole] = useState(localStorage.getItem('admin_role'))
  const [activeTab, setActiveTab] = useState('pending')
  const [liveCount, setLiveCount] = useState<number | null>(null)
  const [mobileNavOpen, setMobileNavOpen] = useState(false)
  const username = localStorage.getItem('admin_user') || 'Staff'

  useEffect(() => {
    const onExpired = () => {
      setIsAuthenticated(false)
      setRole(null)
    }
    window.addEventListener('admin-session-expired', onExpired)
    return () => window.removeEventListener('admin-session-expired', onExpired)
  }, [])

  useEffect(() => {
    if (!isAuthenticated) return
    const fetchCount = async () => {
      try {
        const status = await api.getQueueStatus()
        setLiveCount(status.total_in_queue)
      } catch (e) {
        console.error('Status fetch failed', e)
      }
    }
    fetchCount()
    const interval = setInterval(fetchCount, 15000)
    return () => clearInterval(interval)
  }, [isAuthenticated])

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

  const isMenuDisplay =
    new URLSearchParams(window.location.search).get('view') === 'menu-display'

  if (isMenuDisplay) {
    return <MenuDisplayPreview />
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
    <div className="app-shell">
      <header className="topbar">
        <div className="topbar-left">
          <button
            className="topbar-menu-btn"
            onClick={() => setMobileNavOpen(prev => !prev)}
            title="Toggle menu"
            aria-label="Toggle menu"
          >
            <Menu size={18} strokeWidth={1.75} />
          </button>
          <div className="topbar-brand" title="Smart Cafeteria Admin">
            <div className="topbar-logo">SC</div>
          </div>
          <div className="topbar-breadcrumb">
            <span className="crumb-root">Smart Cafeteria</span>
            <span className="crumb-sep">/</span>
            <span className="crumb-current">{TAB_LABELS[activeTab] || 'Dashboard'}</span>
          </div>
        </div>

        <div className="topbar-right">
          {api.isDemoMode() && (
            <span
              className="topbar-live"
              style={{
                color: 'var(--primary)',
                borderColor: 'rgba(139, 0, 55, 0.25)',
                background: 'rgba(139, 0, 55, 0.06)',
              }}
              title="Read-only demo mode — sign out to use a real admin account"
            >
              Demo · Read-only
            </span>
          )}
          <div className="topbar-live" title="Students currently in queue">
            <span className="topbar-live-dot" />
            <span>{liveCount !== null ? `${liveCount} waiting` : 'Live'}</span>
          </div>
          <span className="topbar-divider" />
          <div className="topbar-user" title={`${username} (${role || 'STAFF'})`}>
            <span className="topbar-avatar">{username.charAt(0).toUpperCase()}</span>
            <span className="topbar-username">{username}</span>
          </div>
          <button
            className="topbar-icon-btn"
            onClick={handleLogout}
            title="Logout"
            aria-label="Logout"
          >
            <LogOut size={16} strokeWidth={1.75} />
          </button>
        </div>
      </header>

      <div className="dashboard-container">
        <Sidebar
          activeTab={activeTab}
          setActiveTab={setActiveTab}
          mobileOpen={mobileNavOpen}
          onCloseMobile={() => setMobileNavOpen(false)}
        />

        <main className="main-content">
          {renderContent()}
        </main>
      </div>
    </div>
  )
}

export default App
