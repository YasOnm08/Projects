import {
  ChangeDetectorRef,
  Component,
  ElementRef,
  OnDestroy,
  OnInit,
  ViewChild,
  inject,
  signal,
} from '@angular/core';
import { FormsModule } from '@angular/forms';
import { ActivatedRoute } from '@angular/router';
import { Message, ChatService } from '../../services/chat.service';
import { AuthService } from '../../services/auth.service';
import { MarkdownPipe } from '../../pipes/markdown.pipe';

@Component({
  selector: 'app-chat',
  imports: [FormsModule, MarkdownPipe],
  templateUrl: './chat.component.html',
  styleUrl: './chat.component.css',
})
export class ChatComponent implements OnInit, OnDestroy {
  private route = inject(ActivatedRoute);
  private service = inject(ChatService);
  private auth = inject(AuthService);
  private cdr = inject(ChangeDetectorRef);

  messages = signal<Message[]>([]);
  streamingText = signal('');
  isStreaming = signal(false);
  isLoading = signal(false);
  inputText = '';

  private ws: WebSocket | null = null;

  @ViewChild('messagesEl') messagesEl!: ElementRef<HTMLElement>;

  ngOnInit() {
    this.route.paramMap.subscribe((params) => {
      const chatId = params.get('id');
      if (chatId) this.loadChat(chatId);
    });
  }

  ngOnDestroy() {
    this.ws?.close();
  }

  private loadChat(chatId: string) {
    this.ws?.close();
    this.messages.set([]);
    this.streamingText.set('');
    this.isStreaming.set(false);
    this.isLoading.set(true);

    this.service.getChat(chatId).subscribe((chat) => {
      const msgs = (chat.messages ?? []).filter((m) => m.text?.trim());
      this.messages.set(msgs);
      this.isLoading.set(false);
      this.connectWebSocket(chatId);
      setTimeout(() => this.scrollToBottom(), 0);
    });
  }

  private connectWebSocket(chatId: string) {
    const origin = 'ws://localhost:8000';
    const token = this.auth.token();
    this.ws = new WebSocket(`${origin}/chat/${chatId}?token=${encodeURIComponent(token ?? '')}`);

    this.ws.onmessage = (event) => {
      const data = JSON.parse(event.data);

      if (data.type === 'started') {
        this.streamingText.set('');
        this.isStreaming.set(true);
        this.cdr.detectChanges();
        this.scrollToBottom();
      } else if (data.type === 'chunk') {
        this.streamingText.update((t) => t + data.text);
        this.cdr.detectChanges();
        this.scrollToBottom();
      } else if (data.type === 'complete') {
        const final = this.streamingText();
        if (final) {
          this.messages.update((msgs) => [...msgs, { role: 'assistant', text: final }]);
        }
        this.streamingText.set('');
        this.isStreaming.set(false);
        this.scrollToBottom();
        this.service.loadHistories();
      } else if (data.type === 'error') {
        this.isStreaming.set(false);
      }
    };

    this.ws.onerror = () => this.isStreaming.set(false);
    this.ws.onclose = () => this.isStreaming.set(false);
  }

  sendMessage() {
    const text = this.inputText.trim();
    if (!text || this.isStreaming() || !this.ws || this.ws.readyState !== WebSocket.OPEN) return;

    this.messages.update((msgs) => [...msgs, { role: 'user', text }]);
    this.inputText = '';
    this.ws.send(JSON.stringify({ message: text }));
    this.scrollToBottom();
  }

  onEnterPress(event: KeyboardEvent) {
    if (event.key === 'Enter' && !event.shiftKey) {
      event.preventDefault();
      this.sendMessage();
    }
  }

  private scrollToBottom() {
    setTimeout(() => {
      const el = this.messagesEl?.nativeElement;
      if (el) el.scrollTop = el.scrollHeight;
    }, 0);
  }
}
