import QtQuick

// Lò xo vật lý thật cho Behavior. token: spatialFast (nảy, nhanh) · spatialDefault · spatialSlow.
// Khác curve bezier: bị ngắt giữa chừng vẫn giữ vận tốc, nên chuyển động không bao giờ khựng.
SpringAnimation {
    property string token: "spatialDefault"
    spring: Config.springQs(token)
    damping: Config.springQd(token)
    epsilon: 0.003
}
