import { Component, inject, OnInit } from '@angular/core';
import { Router, RouterLink, RouterLinkActive } from '@angular/router';
import { AuthService } from '../../services/auth.service';
import { Chat, ChatService } from '../../services/chat.service';

@Component({
  selector: 'app-sidebar',
  imports: [RouterLink, RouterLinkActive],
  templateUrl: './sidebar.component.html',
  styleUrl: './sidebar.component.css',
})
export class SidebarComponent implements OnInit {
  service = inject(ChatService);
  auth = inject(AuthService);
  private router = inject(Router);

  ngOnInit() {
    this.service.loadHistories();
  }

  getChatTitle(chat: Chat): string {
    const first = chat.messages.find((m) => m.text?.trim());
    return first ? first.text.slice(0, 45) : 'New Chat';
  }

  createNewChat() {
    this.service.createChat().subscribe((res) => {
      this.service.loadHistories();
      this.router.navigate(['/chat', res.chat_id]);
    });
  }

  logout() {
    this.auth.logout();
    this.router.navigate(['/login']);
  }

  deleteChat(chatId: string, event: MouseEvent) {
    event.preventDefault();
    event.stopPropagation();
    this.service.deleteChat(chatId).subscribe(() => {
      this.service.loadHistories();
      if (this.router.url.includes(chatId)) {
        this.router.navigate(['/']);
      }
    });
  }
}
