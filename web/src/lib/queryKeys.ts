export const QUERY_KEYS = {
  inbox: (page: number) => ['teacher', 'inbox', page],
  students: (page: number) => ['teacher', 'students', page],
  activityDetail: (id: string) => ['activity', id],
} as const;
