import { CommonModule } from '@angular/common';
import { Component, computed, inject } from '@angular/core';
import { HttpService } from '../../services/http.service';

@Component({
  selector: 'app-header',
  imports: [CommonModule],
  templateUrl: './header.component.html',
  styleUrl: './header.component.scss',
})
export class HeaderComponent {
  protected httpService = inject(HttpService);
  protected $statusMessage = computed(() =>
    this.httpService.$isOnline() ? 'Online' : 'Offline'
  );
}
