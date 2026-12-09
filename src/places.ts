// Coaching areas of Sikar. Coordinates are APPROXIMATE placeholders:
// replace them with points checked on Google Maps before launch.
export interface Place { id: string; name: string; nameHi: string; lat: number; lng: number }

export const AREAS: Place[] = [
  { id: 'piprali', name: 'Piprali Road', nameHi: 'पिपराली रोड', lat: 27.6235, lng: 75.1525 },
  { id: 'nawalgarh', name: 'Nawalgarh Road', nameHi: 'नवलगढ़ रोड', lat: 27.6205, lng: 75.1610 },
  { id: 'jaipur', name: 'Jaipur Road', nameHi: 'जयपुर रोड', lat: 27.5990, lng: 75.1560 },
  { id: 'radhakishanpura', name: 'Radhakishanpura', nameHi: 'राधाकिशनपुरा', lat: 27.6150, lng: 75.1450 },
]
