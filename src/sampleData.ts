import type { Hostel } from './types'

// SAMPLE hostels for testing the app. Names, places and prices are made up.
// Once Supabase is connected, real verified hostels replace these.
const base = {
  roomTypes: ['2-sharing', '3-sharing'],
  photos: [] as string[],
  phone: null,
  isSample: true,
  hospitalKm: null,
  policeKm: null,
}

export const SAMPLE_HOSTELS: Hostel[] = [
  {
    ...base, id: 's1', name: 'Saraswati Girls Residency', gender: 'girls', area: 'Piprali Road',
    address: 'Near [LANDMARK], Piprali Road', lat: 27.6248, lng: 75.1540,
    pricePerMonth: 8500, messIncluded: true, vegOnly: true, bedsVacant: 6,
    amenities: ['RO water', 'Wi-Fi', 'Study hall', 'Laundry'],
    safety: { femaleWarden: true, wardenOnSite: true, cctv: true, biometricGate: true, inTime: '20:00', staffPoliceVerified: true, fireSafety: true },
    onMainRoad: true, streetLit: true, verifiedOn: '2026-11-20',
  },
  {
    ...base, id: 's2', name: 'Aarohi Girls Hostel', gender: 'girls', area: 'Piprali Road',
    address: 'Lane 3, Piprali Road', lat: 27.6270, lng: 75.1500,
    pricePerMonth: 7200, messIncluded: true, vegOnly: true, bedsVacant: 3,
    amenities: ['RO water', 'AC rooms', 'Wi-Fi'],
    safety: { femaleWarden: true, wardenOnSite: true, cctv: true, biometricGate: false, inTime: '20:30', staffPoliceVerified: true, fireSafety: false },
    onMainRoad: false, streetLit: true, verifiedOn: '2026-11-24',
  },
  {
    ...base, id: 's3', name: 'Gargi Kanya Chhatravas', gender: 'girls', area: 'Nawalgarh Road',
    address: 'Behind [LANDMARK], Nawalgarh Road', lat: 27.6190, lng: 75.1635,
    pricePerMonth: 6800, messIncluded: true, vegOnly: true, bedsVacant: 10,
    amenities: ['RO water', 'Study hall', 'Library'],
    safety: { femaleWarden: true, wardenOnSite: false, cctv: true, biometricGate: false, inTime: '19:30', staffPoliceVerified: false, fireSafety: true },
    onMainRoad: true, streetLit: true, verifiedOn: null,
  },
  {
    ...base, id: 's4', name: 'Vidya Kunj Residency', gender: 'boys', area: 'Nawalgarh Road',
    address: 'Nawalgarh Road', lat: 27.6215, lng: 75.1590,
    pricePerMonth: 6500, messIncluded: true, vegOnly: false, bedsVacant: 8,
    amenities: ['Wi-Fi', 'Study hall', 'Gym'],
    safety: { femaleWarden: false, wardenOnSite: true, cctv: true, biometricGate: true, inTime: '21:00', staffPoliceVerified: true, fireSafety: true },
    onMainRoad: true, streetLit: true, verifiedOn: '2026-11-18',
  },
  {
    ...base, id: 's5', name: 'Shiksha Boys Hostel', gender: 'boys', area: 'Piprali Road',
    address: 'Piprali Road', lat: 27.6225, lng: 75.1505,
    pricePerMonth: 5900, messIncluded: true, vegOnly: true, bedsVacant: 12,
    amenities: ['RO water', 'Laundry'],
    safety: { femaleWarden: false, wardenOnSite: true, cctv: false, biometricGate: false, inTime: '21:30', staffPoliceVerified: false, fireSafety: false },
    onMainRoad: false, streetLit: false, verifiedOn: null,
  },
  {
    ...base, id: 's6', name: 'Meera Girls PG', gender: 'girls', area: 'Radhakishanpura',
    address: 'Radhakishanpura', lat: 27.6140, lng: 75.1440,
    pricePerMonth: 7800, messIncluded: true, vegOnly: true, bedsVacant: 4,
    amenities: ['AC rooms', 'Wi-Fi', 'Laundry', 'Study hall'],
    safety: { femaleWarden: true, wardenOnSite: true, cctv: true, biometricGate: true, inTime: '20:00', staffPoliceVerified: true, fireSafety: true },
    onMainRoad: true, streetLit: true, verifiedOn: '2026-12-02',
  },
]
