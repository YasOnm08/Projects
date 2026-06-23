import { HttpClient, HttpHeaders } from '@angular/common/http';
import { Injectable, signal } from '@angular/core';
import { map } from 'rxjs';

const API = 'http://localhost:8000';

export interface AuthUser {
  user_id: string;
  username: string;
}

export interface AuthResponse {
  access_token: string;
  user_id: string;
  username: string;
}

@Injectable({ providedIn: 'root' })
export class AuthService {
  token = signal<string | null>(localStorage.getItem('local_ai_token'));
  currentUser = signal<AuthUser | null>(
    JSON.parse(localStorage.getItem('local_ai_user') ?? 'null')
  );

  constructor(private http: HttpClient) {}

  isAuthenticated(): boolean {
    return !!this.token();
  }

  authHeaders(): HttpHeaders {
    const token = this.token();
    return token
      ? new HttpHeaders({ Authorization: `Bearer ${token}` })
      : new HttpHeaders();
  }

  login(username: string, password: string) {
    return this.http
      .post<AuthResponse>(`${API}/login`, { username, password })
      .pipe(
        map((res) => {
          this.setSession(res);
          return res;
        })
      );
  }

  register(username: string, password: string) {
    return this.http
      .post<AuthResponse>(`${API}/register`, { username, password })
      .pipe(
        map((res) => {
          this.setSession(res);
          return res;
        })
      );
  }

  logout() {
    this.token.set(null);
    this.currentUser.set(null);
    localStorage.removeItem('local_ai_token');
    localStorage.removeItem('local_ai_user');
  }

  private setSession(result: AuthResponse) {
    this.token.set(result.access_token);
    const user = { user_id: result.user_id, username: result.username };
    this.currentUser.set(user);
    localStorage.setItem('local_ai_token', result.access_token);
    localStorage.setItem('local_ai_user', JSON.stringify(user));
  }
}
