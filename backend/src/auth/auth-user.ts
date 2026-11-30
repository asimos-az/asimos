export type UserRole = 'seeker' | 'employer' | 'admin';
export type AccountStatus = 'active' | 'pending_approval' | 'changes_requested' | 'suspended' | 'banned';

/** The signed-in caller. Role and status are read from the database on every request, never from token claims. */
export interface AuthUser {
  id: string;
  email: string | null;
  role: UserRole;
  status: AccountStatus;
}
