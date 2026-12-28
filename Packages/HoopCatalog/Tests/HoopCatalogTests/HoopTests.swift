import Testing
import EmbroideryCore
import HoopCatalog

@Test func hoopFit() throws {
    var b = Bounds()
    b.maxX = 1200; b.maxY = 1700
    #expect(Hoop(width:130,height:180).fit(b) == .fits)
    #expect(Hoop(width:180,height:130).fit(b) == .rotated)
    #expect(Hoop(width:100,height:100).fit(b) == .no)
}
@Test func circularAndMarginFit() {
    var b = Bounds()
    b.minX = -100; b.maxX = 500; b.maxY = 800
    let result = Hoop(width:100,height:100,margin:5).evaluate(b)
    #expect(result.status == .fits)
    #expect(result.horizontalClearance == 30)
    #expect(result.centerOffsetX == -20)
    #expect(Hoop(width:100,height:100,shape:.circle).fit(b) == .limited)
    let tight = Hoop(width:100,height:100,margin:1,shape:.circle).evaluate(b)
    #expect(tight.status == .no)
    #expect(tight.safetyMarginViolated)
    #expect(Hoop(width:100,height:90,shape:.circle).fit(b) == .unknown)
    #expect(Hoop(width:100,height:100,usableWidth:120).fit(b) == .unknown)
}
