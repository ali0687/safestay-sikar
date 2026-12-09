import { Navigate, Route, Routes } from 'react-router-dom'
import { NotConfigured, OwnerLayout, RequireAuth, StudentLayout } from './components/layout'
import { isConfigured } from './lib/supabase'
import * as A from './pages/admin/Admin'
import Home from './pages/Home'
import Login from './pages/Login'
import { OwnerDashboard, OwnerJoin, OwnerProfilePage } from './pages/owner/OwnerHome'
import { OwnerBookings, OwnerEnquiries } from './pages/owner/OwnerInbox'
import { OwnerProperties } from './pages/owner/OwnerProperties'
import PropertyEditor from './pages/owner/PropertyEditor'
import ProfileSetup, { EditProfile } from './pages/ProfileSetup'
import PropertyDetail from './pages/PropertyDetail'
import { BookingRequest, ScheduleVisit } from './pages/Requests'
import Search from './pages/Search'
import { Onboarding, Splash } from './pages/Start'
import { Bookings, ContentPage, Notifications, Profile, Roommates, Saved, SavedSearches } from './pages/Student'

export default function App() {
  if (!isConfigured) return <NotConfigured />
  return (
    <Routes>
      <Route path="/" element={<Splash />} />
      <Route path="/welcome" element={<Onboarding />} />
      <Route path="/login" element={<Login />} />
      <Route path="/setup" element={<RequireAuth><ProfileSetup /></RequireAuth>} />

      <Route element={<StudentLayout />}>
        <Route path="/home" element={<Home />} />
        <Route path="/search" element={<Search />} />
        <Route path="/saved" element={<RequireAuth><Saved /></RequireAuth>} />
        <Route path="/bookings" element={<RequireAuth><Bookings /></RequireAuth>} />
        <Route path="/profile" element={<Profile />} />
      </Route>
      <Route path="/property/:id" element={<PropertyDetail />} />
      <Route path="/property/:id/visit" element={<RequireAuth><ScheduleVisit /></RequireAuth>} />
      <Route path="/property/:id/book" element={<RequireAuth><BookingRequest /></RequireAuth>} />
      <Route path="/notifications" element={<RequireAuth><Notifications /></RequireAuth>} />
      <Route path="/profile/edit" element={<RequireAuth><EditProfile /></RequireAuth>} />
      <Route path="/saved-searches" element={<RequireAuth><SavedSearches /></RequireAuth>} />
      <Route path="/page/:slug" element={<ContentPage />} />
      <Route path="/roommates" element={<RequireAuth><Roommates /></RequireAuth>} />

      <Route path="/owner/join" element={<RequireAuth><OwnerJoin /></RequireAuth>} />
      <Route element={<OwnerLayout />}>
        <Route path="/owner" element={<OwnerDashboard />} />
        <Route path="/owner/properties" element={<OwnerProperties />} />
        <Route path="/owner/enquiries" element={<OwnerEnquiries />} />
        <Route path="/owner/bookings" element={<OwnerBookings />} />
        <Route path="/owner/profile" element={<OwnerProfilePage />} />
      </Route>
      <Route path="/owner/properties/new" element={<RequireAuth><PropertyEditor /></RequireAuth>} />
      <Route path="/owner/properties/:id/edit" element={<RequireAuth><PropertyEditor /></RequireAuth>} />

      <Route path="/admin" element={<A.AdminLayout />}>
        <Route index element={<A.AdminOverview />} />
        <Route path="properties" element={<A.AdminProperties />} />
        <Route path="owners" element={<A.AdminOwners />} />
        <Route path="users" element={<A.AdminUsers />} />
        <Route path="bookings" element={<A.AdminBookings />} />
        <Route path="enquiries" element={<A.AdminEnquiries />} />
        <Route path="reviews" element={<A.AdminReviews />} />
        <Route path="reports" element={<A.AdminReports />} />
        <Route path="locations" element={<A.AdminLocations />} />
        <Route path="categories" element={<A.AdminCategories />} />
        <Route path="content" element={<A.AdminContent />} />
        <Route path="settings" element={<A.AdminSettings />} />
        <Route path="logs" element={<A.AdminLogs />} />
      </Route>
      <Route path="*" element={<Navigate to="/home" replace />} />
    </Routes>
  )
}
