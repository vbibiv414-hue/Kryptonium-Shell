pragma Singleton
import Quickshell
import QtQuick

Singleton {
    id: root

    property real lat: 10.9574
    property real lon: 106.8426
    property real tempC: NaN
    property int code: -1
    property real feels: NaN
    property real humidity: NaN
    property real wind: NaN
    property var daily: []
    readonly property string tempText: isNaN(tempC) ? "..." : Math.round(tempC) + "°C"

    function refresh() {
        const xhr = new XMLHttpRequest()
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + lat
            + "&longitude=" + lon
            + "&current=temperature_2m,weather_code,apparent_temperature,relative_humidity_2m,wind_speed_10m"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=6"
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200) return
            try {
                const d = JSON.parse(xhr.responseText)
                root.tempC = d.current.temperature_2m
                root.code = d.current.weather_code
                root.feels = d.current.apparent_temperature
                root.humidity = d.current.relative_humidity_2m
                root.wind = d.current.wind_speed_10m
                const names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
                const out = []
                for (let i = 0; i < d.daily.time.length; i++) {
                    const dt = new Date(d.daily.time[i] + "T12:00:00")
                    out.push({
                        day: names[dt.getDay()],
                        code: d.daily.weather_code[i],
                        max: d.daily.temperature_2m_max[i],
                        min: d.daily.temperature_2m_min[i]
                    })
                }
                root.daily = out
            } catch (e) {}
        }
        xhr.open("GET", url)
        xhr.send()
    }

    Timer {
        interval: 900000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
