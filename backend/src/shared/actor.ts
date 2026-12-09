export enum Role {
  Admin = 'admin',
  Manager = 'manager',
  Member = 'member',
}

export interface Actor {
  id: string;
  roles: Role[];
  department: string | null;
}
