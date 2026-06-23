import { inject, Injectable, signal } from '@angular/core';
import { HttpClient, HttpHeaders } from '@angular/common/http';
import { AuthService } from './auth.service';

export interface Message {
  role: 'user' | 'assistant';
  text: string;
  timestamp?: string;
}

export interface Chat {
  chat_id: string;
  created_at: string;
  messages: Message[];
}

const API = 'http://localhost:8000';

@Injectable({ providedIn: 'root' })
export class ChatService {
  private http = inject(HttpClient);
  private auth = inject(AuthService);

  chats = signal<Chat[]>([]);

  private get headers(): HttpHeaders {
    return this.auth.authHeaders();
  }

  loadHistories() {
    this.http
      .get<{ chats: Chat[] }>(`${API}/histories`, {
        headers: this.headers,
      })
      .subscribe((res) => this.chats.set(res.chats));
  }

  createChat(message = '') {
    return this.http.post<{ chat_id: string }>(
      `${API}/newchat`,
      { message },
      { headers: this.headers }
    );
  }

  getChat(chatId: string) {
    return this.http.get<{ chat_id: string; messages: Message[] }>(
      `${API}/chat/${chatId}`,
      { headers: this.headers }
    );
  }

  deleteChat(chatId: string) {
    return this.http.delete(`${API}/chat/${chatId}`, {
      headers: this.headers,
    });
  }
}
