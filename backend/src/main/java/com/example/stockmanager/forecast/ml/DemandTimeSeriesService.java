package com.example.stockmanager.forecast.ml;

import com.example.stockmanager.forecast.ForecastEngineResult;
import com.example.stockmanager.forecast.ForecastModelType;
import com.example.stockmanager.forecast.ForecastStatus;
import com.example.stockmanager.movement.MovementType;
import com.example.stockmanager.movement.StockMovement;
import com.example.stockmanager.movement.StockMovementRepository;
import org.springframework.stereotype.Service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@Service
public class DemandTimeSeriesService {

    private static final int HISTORY_DAYS = 90;

    private final StockMovementRepository stockMovementRepository;

    public DemandTimeSeriesService(StockMovementRepository stockMovementRepository) {
        this.stockMovementRepository = stockMovementRepository;
    }

    public List<ForecastEngine.DailyDemand> buildDailySeries(Long companyId, Long productId) {
        LocalDateTime since = LocalDateTime.now().minusDays(HISTORY_DAYS);
        List<StockMovement> movements = stockMovementRepository
                .findByCompanyIdAndProductIdAndTypeAndCreatedAtAfterOrderByCreatedAtAsc(
                        companyId, productId, MovementType.OUT, since);

        Map<LocalDate, Double> byDay = new LinkedHashMap<>();
        LocalDate start = LocalDate.now().minusDays(HISTORY_DAYS - 1L);
        LocalDate end = LocalDate.now();
        for (LocalDate d = start; !d.isAfter(end); d = d.plusDays(1)) {
            byDay.put(d, 0.0);
        }

        for (StockMovement movement : movements) {
            LocalDate day = movement.getCreatedAt().toLocalDate();
            if (byDay.containsKey(day)) {
                byDay.merge(day, (double) movement.getQuantity(), Double::sum);
            }
        }

        List<ForecastEngine.DailyDemand> series = new ArrayList<>();
        byDay.forEach((date, qty) -> series.add(new ForecastEngine.DailyDemand(
                date, qty, date.getDayOfWeek().getValue(), date.getMonthValue())));
        return series;
    }

    public long countMovements(Long companyId, Long productId) {
        return stockMovementRepository.countByCompanyIdAndProductId(companyId, productId);
    }

    public int sumLast30Days(List<ForecastEngine.DailyDemand> series) {
        LocalDate cutoff = LocalDate.now().minusDays(30);
        return (int) Math.round(series.stream()
                .filter(d -> !d.date().isBefore(cutoff))
                .mapToDouble(ForecastEngine.DailyDemand::quantity)
                .sum());
    }

    public int sumLast90Days(List<ForecastEngine.DailyDemand> series) {
        return (int) Math.round(series.stream()
                .mapToDouble(ForecastEngine.DailyDemand::quantity)
                .sum());
    }

    public int countNonZeroDays(List<ForecastEngine.DailyDemand> series) {
        return (int) series.stream().filter(d -> d.quantity() > 0).count();
    }

    public String computeTrend(List<ForecastEngine.DailyDemand> series) {
        double recent = averageForWindow(series, 30, 0);
        double mid = averageForWindow(series, 30, 30);
        double old = averageForWindow(series, 30, 60);
        double earlyAvg = (old + mid) / 2.0;
        if (earlyAvg <= 0 && recent > 0) {
            return "INCREASING";
        }
        if (earlyAvg <= 0) {
            return "STABLE";
        }
        double changeRatio = (recent - earlyAvg) / earlyAvg;
        if (changeRatio > 0.15) {
            return "INCREASING";
        }
        if (changeRatio < -0.15) {
            return "DECREASING";
        }
        return "STABLE";
    }

    private double averageForWindow(List<ForecastEngine.DailyDemand> series, int windowDays, int offsetFromEnd) {
        LocalDate end = LocalDate.now().minusDays(offsetFromEnd);
        LocalDate start = end.minusDays(windowDays - 1L);
        double sum = series.stream()
                .filter(d -> !d.date().isBefore(start) && !d.date().isAfter(end))
                .mapToDouble(ForecastEngine.DailyDemand::quantity)
                .sum();
        return sum / windowDays;
    }

    public LocalDate estimateDepletionDate(int currentStock, double dailyConsumption) {
        if (dailyConsumption <= 0) {
            return null;
        }
        long days = (long) Math.ceil(currentStock / dailyConsumption);
        return LocalDate.now().plus(days, ChronoUnit.DAYS);
    }
}
