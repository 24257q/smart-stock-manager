package com.example.stockmanager.realtime;

import org.springframework.stereotype.Component;
import org.springframework.web.servlet.mvc.method.annotation.SseEmitter;

import java.io.IOException;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

@Component
public class RealtimeBroadcaster {

    private final Map<Long, CopyOnWriteArrayList<SseEmitter>> companyEmitters = new ConcurrentHashMap<>();

    public SseEmitter subscribe(Long companyId) {
        SseEmitter emitter = new SseEmitter(0L);
        companyEmitters.computeIfAbsent(companyId, k -> new CopyOnWriteArrayList<>()).add(emitter);

        emitter.onCompletion(() -> removeEmitter(companyId, emitter));
        emitter.onTimeout(() -> removeEmitter(companyId, emitter));
        emitter.onError(e -> removeEmitter(companyId, emitter));

        try {
            emitter.send(SseEmitter.event().name("connected").data("ok"));
        } catch (IOException e) {
            removeEmitter(companyId, emitter);
        }

        return emitter;
    }

    public void broadcast(Long companyId, String eventType, Object payload) {
        List<SseEmitter> emitters = companyEmitters.get(companyId);
        if (emitters == null || emitters.isEmpty()) {
            return;
        }
        RealtimeEvent event = new RealtimeEvent(eventType, payload);
        for (SseEmitter emitter : emitters) {
            try {
                emitter.send(SseEmitter.event().name(eventType).data(event));
            } catch (IOException e) {
                removeEmitter(companyId, emitter);
            } catch (IllegalStateException e) {
                removeEmitter(companyId, emitter);
            }
        }
    }

    private void removeEmitter(Long companyId, SseEmitter emitter) {
        List<SseEmitter> emitters = companyEmitters.get(companyId);
        if (emitters != null) {
            emitters.remove(emitter);
        }
        try {
            emitter.complete();
        } catch (Exception ignored) {
            // Emitter may already be closed after an async error.
        }
    }
}
