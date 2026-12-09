export type Gender = 'girls' | 'boys'

export interface Safety {
  femaleWarden: boolean
  wardenOnSite: boolean
  cctv: boolean
  biometricGate: boolean
  inTime: string | null // e.g. "20:00"
  staffPoliceVerified: boolean
  fireSafety: boolean
}

export interface Hostel {
  id: string
  name: string
  gender: Gender
  area: string
  address: string
  lat: number
  lng: number
  pricePerMonth: number // INR, with mess unless noted
  messIncluded: boolean
  vegOnly: boolean
  bedsVacant: number
  roomTypes: string[]
  amenities: string[]
  safety: Safety
  onMainRoad: boolean
  streetLit: boolean
  hospitalKm: number | null
  policeKm: number | null
  verifiedOn: string | null // ISO date of our team's visit
  phone: string | null
  photos: string[]
  isSample?: boolean
}

export interface VisitRequest {
  hostelId: string
  name: string
  phone: string
  date: string
  forWhom: 'self' | 'child'
}

export interface OwnerApplication {
  ownerName: string
  phone: string
  hostelName: string
  area: string
  gender: Gender
  beds: number
  notes: string
}
